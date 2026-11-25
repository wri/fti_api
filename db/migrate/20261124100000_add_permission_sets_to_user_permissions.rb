class AddPermissionSetsToUserPermissions < ActiveRecord::Migration[8.0]
  def change
    add_column :user_permissions, :permission_sets, :string, array: true, default: [], null: false
  end
end
