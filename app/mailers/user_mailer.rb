class UserMailer < ApplicationMailer
  include Rails.application.routes.url_helpers

  def forgotten_password(user)
    @reset_url = generate_reset_url(user)
    @user = user
    mail(
      to: user.email,
      subject: I18n.t("user_mailer.forgotten_password.subject"),
      tracking_settings: {
        click_tracking: {
          enable: false,
          enable_text: false
        }
      }
    )
  end

  def user_acceptance(user)
    @user = user
    mail(to: user.email, subject: I18n.t("user_mailer.user_acceptance.subject"))
  end

  def inactive_account_warning(user, disable_date)
    @user = user
    @disable_date = disable_date
    @link = generate_app_url(user)
    mail(to: user.email, subject: I18n.t("user_mailer.inactive_account_warning.subject", disable_date: I18n.l(disable_date)))
  end

  def account_deactivated_for_inactivity(user)
    @user = user
    mail(to: user.email, subject: I18n.t("user_mailer.account_deactivated_for_inactivity.subject"))
  end

  private

  def generate_reset_url(user)
    if user.admin? || user.staff?
      edit_user_password_url(reset_password_token: generate_reset_token(user))
    elsif user.ngo_manager? || user.ngo?
      ENV["OBSERVATIONS_TOOL_URL"] + "/reset-password?reset_password_token=" + generate_reset_token(user)
    else
      ENV["FRONTEND_URL"] + "/reset-password?reset_password_token=" + generate_reset_token(user)
    end
  end

  def generate_app_url(user)
    if user.admin? || user.staff?
      admin_root_url
    elsif user.observation_tool_user?
      ENV["OBSERVATIONS_TOOL_URL"]
    else
      ENV["FRONTEND_URL"]
    end
  end

  def generate_reset_token(user)
    token, hashed = Devise.token_generator.generate(User, :reset_password_token)
    user.update!(reset_password_token: hashed, reset_password_sent_at: DateTime.now) unless user.new_record? # workaround for mailer previews
    token
  end
end
