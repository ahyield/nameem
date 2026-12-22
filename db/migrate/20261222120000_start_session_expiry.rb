# Sessions now expire after a while without a visit, counted from updated_at, which nothing kept current
# until now. Start everyone's count today so nobody is signed out by the change.
class StartSessionExpiry < ActiveRecord::Migration[8.2]
  def up
    execute "UPDATE sessions SET updated_at = UTC_TIMESTAMP(6)"
  end

  def down; end
end
