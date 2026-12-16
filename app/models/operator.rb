# frozen_string_literal: true

# == Schema Information
#
# Table name: operators
#
#  id                      :integer          not null, primary key
#  operator_type           :string
#  country_id              :integer
#  created_at              :datetime         not null
#  updated_at              :datetime         not null
#  is_active               :boolean          default(TRUE), not null
#  logo                    :string
#  operator_id             :string
#  fa_id                   :string
#  address                 :string
#  website                 :string
#  approved                :boolean          default(TRUE), not null
#  holding_id              :integer
#  country_doc_rank        :integer
#  country_operators       :integer
#  name                    :string
#  slug                    :string
#  details                 :string
#  details_translated_from :string
#

class Operator < ApplicationRecord
  has_paper_trail skip: %i[country_doc_rank country_operators]

  include Translatable

  translates_with_versions :details, touch: true
  active_admin_translates :details

  attr_accessor :force_translations_from
  AUTOMATICALLY_TRANSLATABLE_FIELDS = %w[details]

  class Translation
    normalizes :details, with: -> { it.strip }
  end

  mount_base64_uploader :logo, LogoUploader
  attr_accessor :delete_logo

  TYPES = ["Logging company", "Artisanal", "Community forest", "Estate", "Industrial agriculture", "Mining company",
    "Sawmill", "Other", "Unknown"].freeze

  normalizes :name, :address, :website, with: -> { it.strip }

  belongs_to :country, inverse_of: :operators, optional: true
  belongs_to :holding, inverse_of: :operators, optional: true
  has_many :all_operator_documents, class_name: "OperatorDocument"

  has_many :observations, -> { active }, inverse_of: :operator, dependent: :nullify
  has_many :all_observations, class_name: "Observation", inverse_of: :operator, dependent: :nullify
  has_many :users, inverse_of: :operator, dependent: :destroy

  has_many :observation_operators, dependent: :destroy
  has_many :relevant_observations, through: :observation_operators, source: :observation

  has_many :fmu_operators, -> { where(current: true) }, inverse_of: :operator, dependent: :destroy
  has_many :fmus, through: :fmu_operators
  has_many :all_fmu_operators, class_name: "FmuOperator", inverse_of: :operator, dependent: :destroy
  has_many :all_fmus, through: :all_fmu_operators, source: :fmu

  has_many :operator_documents
  has_many :operator_document_countries
  has_many :operator_document_fmus

  has_many :operator_document_histories
  has_many :operator_document_country_histories
  has_many :operator_document_fmu_histories

  has_many :score_operator_documents
  has_one :score_operator_document, -> { current }, class_name: "ScoreOperatorDocument", inverse_of: :operator
  has_many :score_operator_observations
  has_one :score_operator_observation, -> { current }, class_name: "ScoreOperatorObservation", inverse_of: :operator

  has_many :sawmills

  accepts_nested_attributes_for :fmu_operators, :all_fmu_operators

  before_validation { remove_logo! if delete_logo == "1" }

  before_save :set_slug, if: :name_changed?

  after_create :create_operator_id
  after_create :create_documents

  after_update :recalculate_scores, if: :saved_change_to_approved?
  after_update_commit :clean_document_cache, if: :saved_change_to_approved?
  after_update :create_documents, if: -> { saved_change_to_fa_id? && fa_id_before_last_save.blank? }
  after_update :refresh_ranking, if: -> { saved_change_to_fa_id? || saved_change_to_is_active? }

  after_commit :auto_translate, if: :force_translations_from

  validates :name, presence: true, uniqueness: {case_sensitive: false}
  validates :website, url: true
  validates :operator_type, inclusion: {in: TYPES, message: "can't be %{value}. Valid values are: #{TYPES.join(", ")} "}
  validates :country, presence: true, on: :create, unless: :special_unknown?

  scope :by_name_asc, -> { order(name: :asc) }

  scope :active, -> { where(is_active: true) }
  scope :inactive, -> { where(is_active: false) }
  scope :fa_operator, -> { where("fa_id <> ''") }
  scope :approved, -> { where(approved: true) }
  scope :newsletter_eligible, -> { active.approved.fa_operator }

  scope :filter_by_country_ids, ->(country_ids) { where(country_id: country_ids.split(",")) }

  # Returns the operators that should have documents for a particular country
  # When that country is null, it returns the list of operators that should have generic documents
  scope :for_document_country, ->(country_id) {
    if country_id.nil?
      fa_operator.where.not(country_id: Country.active.uniq.select(:id))
    else
      fa_operator.where(country_id: country_id)
    end
  }

  class << self
    def operator_select
      by_name_asc.map { |c| [c.name, c.id] }
    end

    def types
      TYPES
    end

    def translated_types
      types.map { |t| [translated_type(t), t] }
    end

    def translated_type(type)
      type.presence && I18n.t("operator_types.#{type}", default: type)
    end
  end

  def cache_key
    super + "-" + Globalize.locale.to_s
  end

  def publication_authorization_signed?
    approved?
  end

  def holding_users
    holding&.users || User.none
  end

  def all_users
    users.or(holding_users)
  end

  # users of the producer's country who can review its documents (admins and private sector staff)
  def responsible_admins
    return User.none if country.nil?

    country.responsible_admins.where(id: User.responsible_admin_candidates.select(:id))
  end

  def can_hard_delete?
    all_fmus.with_deleted.none? &&
      all_observations.with_deleted.none? &&
      relevant_observations.with_deleted.none? &&
      users.none? &&
      operator_documents.with_deleted.none? &&
      !special_unknown?
  end

  def set_slug
    self.slug = name.parameterize
  end

  def name
    return I18n.t("filters.unknown") if special_unknown?

    super
  end

  def special_unknown?
    slug == "unknown"
  end

  private

  def auto_translate
    TranslationJob.perform_later(self, force_translations_from) if force_translations_from.present?
  end

  def recalculate_scores
    ScoreOperatorDocument.recalculate!(self)
  end

  def clean_document_cache
    CleanOperatorDocumentCacheJob.perform_later(id)
  end

  def refresh_ranking
    RankingOperatorDocument.refresh_for_country(country)
  end

  # rubocop:disable Rails/SkipsModelValidations
  def create_operator_id
    if country_id.present?
      update_columns(operator_id: "#{country.iso}-unknown-#{id}")
    else
      update_columns(operator_id: "na-unknown-#{id}")
    end
  end
  # rubocop:enable Rails/SkipsModelValidations

  def create_documents
    return if fa_id.blank? || country_id.blank?

    country = RequiredOperatorDocument.where(country_id: country_id).any? ? country_id : nil

    if operator_document_countries.none?
      RequiredOperatorDocumentCountry.where(country_id: country).find_each do |rodc|
        OperatorDocumentCountry.where(required_operator_document_id: rodc.id, operator_id: id).first_or_create do |odc|
          odc.update!(status: OperatorDocument.statuses[:doc_not_provided])
        end
      end
    end

    if operator_document_fmus.none?
      fmu_operators.each(&:update_documents_list)
    end
  end
end
