# frozen_string_literal: true

# == Schema Information
#
# Table name: observers
#
#  id                 :integer          not null, primary key
#  observer_type      :string           not null
#  created_at         :datetime         not null
#  updated_at         :datetime         not null
#  is_active          :boolean          default(TRUE), not null
#  address            :string
#  information_name   :string
#  information_email  :string
#  information_phone  :string
#  data_name          :string
#  data_email         :string
#  data_phone         :string
#  organization_type  :string
#  public_info        :boolean          default(FALSE), not null
#  responsible_qc2_id :integer
#  name               :string           not null
#  responsible_qc1_id :bigint
#

class Observer < ApplicationRecord
  has_paper_trail

  normalizes :name, :address, :information_name, :data_name, :information_phone, :data_phone, with: -> { it.strip }
  normalizes :information_email, :data_email, with: -> { it.strip.downcase }

  has_many :countries_observers
  has_many :countries, through: :countries_observers

  has_many :observer_observations, dependent: :restrict_with_error
  has_many :observations, through: :observer_observations

  has_many :observation_report_observers, dependent: :restrict_with_error
  has_many :observation_reports, through: :observation_report_observers

  has_many :users, inverse_of: :observer
  has_and_belongs_to_many :managers, join_table: "observer_managers", class_name: "User", dependent: :destroy

  belongs_to :responsible_qc1, class_name: "User", optional: true
  belongs_to :responsible_qc2, class_name: "User", optional: true

  EMAIL_VALIDATOR = /\A([\w+-].?)+@[a-z\d-]+(\.[a-z]+)*\.[a-z]+\z/i

  ORGANIZATION_TYPES = ["NGO", "Academic", "Research Institute", "Private Company", "Other"].freeze

  validates :name, presence: true
  validates :observer_type, presence: true, inclusion: {in: %w[Mandated SemiMandated External Government],
                                                        message: "%{value} is not a valid observer type"}
  validates :organization_type, inclusion: {in: ORGANIZATION_TYPES}, if: :organization_type?

  validates :information_email, format: {with: EMAIL_VALIDATOR, if: :information_email?}
  validates :data_email, format: {with: EMAIL_VALIDATOR, if: :data_email?}

  before_create :set_responsible_qc2
  after_update :move_qc1_observations_to_qc2, if: -> { saved_change_to_responsible_qc1_id?(to: nil) }

  scope :by_name_asc, -> { order(name: :asc) }

  scope :active, -> { where(is_active: true) }
  scope :inactive, -> { where(is_active: false) }
  scope :with_at_least_one_report, -> { where(id: ObservationReport.joins(:observers).select("observers.id").distinct.select("observers.id")) }

  class << self
    def observer_select
      by_name_asc.map { |c| ["#{c.name} (#{c.observer_type})", c.id] }
    end

    def types
      %w[Mandated SemiMandated External Government].freeze
    end

    def translated_types
      types.map { |t| [translated_type(t), t] }
    end

    def translated_type(type)
      type.presence && I18n.t("observer_types.#{type}", default: type)
    end

    def translated_organization_types
      ORGANIZATION_TYPES.map { |t| [translated_organization_type(t), t] }
    end

    def translated_organization_type(type)
      type.presence && I18n.t("organization_types.#{type}", default: type)
    end
  end

  def cache_key
    super + "-" + Globalize.locale.to_s
  end

  def set_responsible_qc2
    return if responsible_qc2.present?

    self.responsible_qc2 = User.where(email: ENV["RESPONSIBLE_EMAIL"].downcase).first
  end

  def move_qc1_observations_to_qc2
    observations
      .includes(:observers)
      .where(validation_status: ["Ready for QC1", "QC1 in progress"])
      .find_each do |observation|
        next if observation.qc1_needed?

        observation.update!(validation_status: "Ready for QC2")
      end
  end
end
