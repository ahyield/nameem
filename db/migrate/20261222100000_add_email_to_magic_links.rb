class AddEmailToMagicLinks < ActiveRecord::Migration[8.2]
  def change
    # The address the code was sent to; when someone changes their email, it's the new one
    add_column :magic_links, :email, :string
    # Codes are stored encrypted and looked up by address, so two people may hold the same one
    remove_index :magic_links, :code, unique: true, name: "index_magic_links_on_code"
    add_index :magic_links, :email
  end
end
