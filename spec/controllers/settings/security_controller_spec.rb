require "rails_helper"

RSpec.describe Settings::SecurityController do
  let(:user) { create(:user) }
  let(:other_user) { create(:user, email: "other@example.com") }

  before { sign_in user }

  describe "GET #edit" do
    it "assigns the current user to @user" do
      get :edit
      expect(assigns(:user)).to eq(user)
    end

    it "returns a successful response" do
      get :edit
      expect(response).to be_successful
    end
  end

  describe "PATCH #update" do
    context "when the email is unchanged and user is confirmed" do
      it "does nothing and returns a successful response" do
        patch :update, params: { user: { email: user.email } }
        expect(response).to have_http_status(:ok)
        expect(flash[:notice]).to be_nil
      end
    end

    context "when the new email belongs to a confirmed user" do
      it "renders the edit template with an error" do
        patch :update, params: { user: { email: other_user.email } }
        expect(response).to render_template(:edit)
        expect(response).to have_http_status(:unprocessable_entity)
        expect(flash.now[:error]).to eq("هذا المستخدم موجود بالفعل")
      end
    end

    context "when the new email belongs to someone who hasn't confirmed it" do
      it "renders the edit template with an error" do
        create(:user, :unconfirmed, email: "pending@example.com")

        patch :update, params: { user: { email: "Pending@example.com " } }
        expect(response).to have_http_status(:unprocessable_content)
        expect(user.reload).to be_confirmed
      end
    end

    context "when there were too many changes in the last hour" do
      it "sends no more codes" do
        allow(described_class.cache_store).to receive(:increment).and_return(11)

        patch :update, params: { user: { email: "newemail@example.com" } }
        expect(MagicLink.count).to eq(0)
        expect(response).to redirect_to(settings_security_path)
        expect(flash[:error]).to eq("عدد المحاولات كبير، يرجى المحاولة لاحقًا")
      end
    end

    context "when the new email isn't an address" do
      it "renders the edit template with an error" do
        patch :update, params: { user: { email: "not-an-email" } }

        expect(response).to have_http_status(:unprocessable_content)
        expect(flash.now[:error]).to eq("البريد الإلكتروني غير صالح")
        expect(MagicLink.count).to eq(0)
      end
    end

    context "when the new email is free" do
      it "sends it a code and leaves the account as it was until the code is entered" do
        old_email = user.email

        patch :update, params: { user: { email: "newemail@example.com" } }

        expect(user.reload).to have_attributes(email: old_email, confirmed: true)
        expect(user.magic_links.sole).to have_attributes(purpose: "confirm_email", email: "newemail@example.com")
        expect(response).to redirect_to(session_magic_link_path)
      end
    end

    context "when the account's own address isn't confirmed yet" do
      it "sends it a new code" do
        user.update!(confirmed: false)

        patch :update, params: { user: { email: user.email } }
        expect(user.magic_links.sole.email).to eq(user.email)
        expect(response).to redirect_to(session_magic_link_path)
      end
    end
  end
end
