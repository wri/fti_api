class AssignPermissionSetsToStaff < ActiveRecord::Migration[8.0]
  STAFF_ROLE = 5

  class UserPermission < ActiveRecord::Base
    self.table_name = "user_permissions"
  end

  def up
    UserPermission.where(user_role: STAFF_ROLE).find_each do |permission|
      overrides = permission.permissions || {}
      sets = []
      # role default grants managing observations, an override can narrow it to read
      sets << "observations_qa" if overrides["observation"].nil? || overrides["observation"].key?("manage")
      sets << "private_sector" if overrides["operator_document"]&.key?("manage")
      permission.update_columns(permission_sets: sets)

      report(permission, sets)
    end
  end

  def down
    UserPermission.where(user_role: STAFF_ROLE).update_all(permission_sets: [])
  end

  private

  def report(permission, sets)
    user = connection.select_one("SELECT id, email, is_active FROM users WHERE id = #{permission.user_id.to_i}")
    return if user.nil?

    qc_observers = connection.select_value("SELECT COUNT(*) FROM observers WHERE #{permission.user_id.to_i} IN (responsible_qc1_id, responsible_qc2_id)").to_i
    countries = connection.select_value("SELECT COUNT(*) FROM country_responsible_admins WHERE user_id = #{permission.user_id.to_i}").to_i
    warnings = []
    warnings << "no QC observers" if sets.include?("observations_qa") && qc_observers.zero?
    warnings << "no responsible countries" if sets.include?("private_sector") && countries.zero?

    say "staff ##{user["id"]} #{user["email"]} active=#{user["is_active"]} sets=#{sets.join(",").presence || "-"}#{" (#{warnings.join(", ")})" if warnings.any?}"
  end
end
