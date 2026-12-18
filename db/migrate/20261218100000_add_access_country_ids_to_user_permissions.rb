class AddAccessCountryIdsToUserPermissions < ActiveRecord::Migration[8.0]
  def change
    add_column :user_permissions, :access_country_ids, :integer, array: true, default: [], null: false
  end
end
