# frozen_string_literal: true

# == Schema Information
#
# Table name: users
#
#  id                              :integer          not null, primary key
#  email                           :string
#  created_at                      :datetime         not null
#  updated_at                      :datetime         not null
#  name                            :string
#  is_active                       :boolean          default(TRUE), not null
#  deactivated_at                  :datetime
#  permissions_request             :integer
#  permissions_accepted            :datetime
#  country_id                      :integer
#  reset_password_token            :string
#  reset_password_sent_at          :datetime
#  sign_in_count                   :integer          default(0), not null
#  current_sign_in_at              :datetime
#  last_sign_in_at                 :datetime
#  current_sign_in_ip              :inet
#  last_sign_in_ip                 :inet
#  encrypted_password              :string           default(""), not null
#  remember_created_at             :datetime
#  observer_id                     :integer
#  operator_id                     :integer
#  holding_id                      :integer
#  locale                          :string           default("en"), not null
#  first_name                      :string
#  last_name                       :string
#  organization_account            :boolean          default(FALSE), not null
#  should_change_password          :boolean          default(FALSE), not null
#  last_inactivity_warning_sent_at :datetime
#  last_activated_at               :datetime
#  failed_attempts                 :integer          default(0), not null
#  unlock_token                    :string
#  locked_at                       :datetime
#

class User < ApplicationRecord
  # Include default devise modules. Others available are:
  # :confirmable, :timeoutable and :omniauthable
  devise :database_authenticatable,
    :recoverable, :rememberable, :trackable, :validatable, :lockable

  PERMISSIONS = %w[operator ngo ngo_manager government]
  PASSWORD_COMPLEXITY_REGEX = /\A(?=.*[a-z])(?=.*[A-Z])(?=.*\d).+\z/

  normalizes :first_name, :last_name, :name, with: -> { it.strip }

  enum :permissions_request, {operator: 1, ngo: 2, ngo_manager: 4, government: 6, holding: 7}

  belongs_to :country, inverse_of: :users, optional: true

  has_one :user_permission
  has_many :observations, inverse_of: :user, dependent: :restrict_with_error
  has_many :modified_observations, inverse_of: :modified_user, class_name: "Observation", dependent: :restrict_with_error
  has_many :observation_reports, inverse_of: :user, dependent: :restrict_with_error
  has_many :operator_document_annexes, inverse_of: :user, dependent: :restrict_with_error
  has_many :operator_documents, inverse_of: :user, dependent: :restrict_with_error
  has_many :operator_document_histories, inverse_of: :user, dependent: :restrict_with_error
  has_many :gov_documents, inverse_of: :user, dependent: :restrict_with_error
  has_many :qc1_observers, inverse_of: :responsible_qc1, class_name: "Observer", dependent: :nullify
  has_many :qc2_observers, inverse_of: :responsible_qc2, class_name: "Observer", dependent: :nullify

  has_and_belongs_to_many :managed_observers, join_table: "observer_managers", class_name: "Observer", dependent: :destroy
  has_and_belongs_to_many :document_notification_countries, join_table: "country_responsible_admins", class_name: "Country", dependent: :destroy

  belongs_to :observer, optional: true
  belongs_to :operator, optional: true
  belongs_to :holding, optional: true

  accepts_nested_attributes_for :user_permission

  validates :email, uniqueness: true
  validates :name, presence: true
  validates :locale, presence: true, inclusion: {in: I18n.available_locales.map(&:to_s)}
  # password length and confirmation match is handled by Devise
  validates :password_confirmation, presence: true, if: -> { password.present? }
  validates :password, format: {with: PASSWORD_COMPLEXITY_REGEX, message: :password_complexity}, if: -> { password.present? }

  validates :user_permission, presence: true
  validates :operator, presence: true, if: -> { user_permission&.operator? }
  validates :observer, presence: true, if: -> { user_permission&.ngo? || user_permission&.ngo_manager? }
  validates :holding, presence: true, if: -> { user_permission&.holding? }

  before_validation :create_from_request, on: :create
  before_validation :clear_unrelated_relations
  before_save :clear_should_change_password, if: -> { will_save_change_to_encrypted_password? }
  after_update :notify_user, if: -> { is_active && saved_change_to_is_active? }

  include Activable
  include Roleable

  scope :recent, -> { order("users.updated_at DESC") }
  scope :inactive, -> { where(is_active: false) }
  scope :access_locked, -> { where.not(locked_at: nil).where(locked_at: unlock_in.ago..) }
  scope :with_roles, ->(role) { joins(:user_permission).where(user_permission: {user_role: role}) }

  delegate :can?, :cannot, to: :ability
  def ability
    @ability ||= Ability.new(self)
  end

  def self.ransackable_attributes(auth_object = nil)
    %w[name first_name last_name email id created_at]
  end

  # search by ids as some users could have the same name, use with in predicate
  ransacker :name, formatter: proc { |name|
    User.all.select { |u| u.name == name }.map(&:id)
  } do |parent|
    parent.table[:id]
  end

  def self.strong_password?(password)
    PASSWORD_COMPLEXITY_REGEX.match?(password) && Devise.password_length.include?(password.length)
  end

  def is_government?(country_id)
    self&.user_permission&.user_role == "government" && self.country_id == country_id
  end

  def is_operator?(operator_id)
    return true if operator? && self.operator_id == operator_id

    is_operator_holding? operator_id
  end

  def is_operator_holding?(operator_id)
    return false unless holding?

    Operator.find_by(id: operator_id)&.holding_id == holding_id
  end

  def all_managed_observer_ids
    [observer_id, *managed_observer_ids].compact.uniq
  end

  def reviewable_observer_ids
    [*qc1_observer_ids, *qc2_observer_ids].compact.uniq
  end

  def quality_controlable_observations
    Observation.joins(:observers).where(observers: {id: qc1_observers.pluck(:id) + qc2_observers.pluck(:id)})
  end

  def operator_ids
    return [operator_id] if operator_id.present?
    return holding.operators.pluck(:id) if holding_id.present?

    []
  end

  def full_name
    "#{first_name} #{last_name}".strip
  end

  def name
    return full_name if full_name.present?
    return organization_name if organization_account?

    half_email.to_s
  end
  alias_method :display_name, :name

  def active_for_authentication?
    super and is_active?
  end

  def inactive_message
    access_locked? ? :locked : "You are not allowed to sign in."
  end

  def send_reset_password_instructions
    I18n.with_locale(locale.presence || I18n.default_locale) do
      UserMailer.forgotten_password(self).deliver_later
    end
  end

  def organization_name
    return operator.name if operator.present? && user_permission&.operator?
    return observer.name if observer.present? && user_permission&.user_role&.starts_with?("ngo")
    return country.name if country.present? && user_permission&.government?

    nil
  end

  private

  def clear_should_change_password
    self.should_change_password = false
  end

  def create_from_request
    return if permissions_request.blank?

    self.user_permission = UserPermission.new(user_role: permissions_request)
    self.permissions_request = nil
  end

  def clear_unrelated_relations
    return if user_permission.blank?

    self.operator = nil unless user_permission.operator?
    self.observer = nil unless user_permission.user_role.starts_with?("ngo")
    self.holding = nil unless user_permission.holding?
  end

  def generate_reset_token(user)
    token = SecureRandom.uuid
    user.update(reset_password_token: token, reset_password_sent_at: DateTime.now)
    user.reset_password_token
  end

  def half_email
    return "" if email.blank?

    index = email.index("@")
    return "" if index.nil? || index.to_i.zero?

    email[0, index.to_i]
  end

  # Sends an email to the user when it is approved
  def notify_user
    I18n.with_locale(locale.presence || I18n.default_locale) do
      UserMailer.user_acceptance(self).deliver_later
    end
  end

  # Devise ActiveJob integration
  def send_devise_notification(notification, *)
    I18n.with_locale(locale.presence || I18n.default_locale) do
      devise_mailer.send(notification, self, *).deliver_later
    end
  end
end
