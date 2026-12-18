class AddCountryIdsToUserPermissions < ActiveRecord::Migration[8.0]
  def change
    add_column :user_permissions, :country_ids, :integer, array: true, default: [], null: false
  end
end
