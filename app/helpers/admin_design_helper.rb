# frozen_string_literal: true

# The classic design, with the top menu and filters in the sidebar, is the default. Outside production admin users
# can switch to the sidebar design (admin_design_switch.js keeps the choice in a cookie).
module AdminDesignHelper
  ADMIN_DESIGN_COOKIE = "admin_design"

  def admin_design_switchable?
    !Rails.env.production?
  end

  def admin_design_classic?
    !admin_design_switchable? || cookies[ADMIN_DESIGN_COOKIE] != "sidebar"
  end
end
