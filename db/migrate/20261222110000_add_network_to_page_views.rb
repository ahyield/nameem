class AddNetworkToPageViews < ActiveRecord::Migration[8.2]
  def change
    # Keyed hash of the network a view came from, never the address itself
    add_column :page_views, :network, :string, limit: 64
    add_index :page_views, %i[viewable_type viewable_id network created_at], name: "index_page_views_on_viewable_and_network"
  end
end
