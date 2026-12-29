# frozen_string_literal: true

# Data of the admin dashboard; scope limits a relation to the records the user can read
class AdminDashboard
  RECENT = 30.days
  LIST_SIZE = 8
  ACTIVITY_VERSIONS = 500
  ACTIVITY_ITEMS = 3

  QC_WAITING = ["Ready for QC1", "Ready for QC2"].freeze
  QC_IN_PROGRESS = ["QC1 in progress", "QC2 in progress"].freeze
  OBSERVATION_STAGES = {
    reviewers: ["Ready for QC1", "QC1 in progress", "Ready for QC2", "QC2 in progress"],
    monitors: ["Needs revision", "Ready for publication"]
  }.freeze
  # neighbours in the bar stay distinguishable for color blind users, mind that when changing the order
  DOCUMENT_STATUSES = %w[valid expired pending invalid not_provided].freeze

  Queue = Data.define(:count, :recent)
  Expiring = Data.define(:count, :peak_date, :peak_count, :from, :to)
  CountryDocuments = Data.define(:country, :counts, :total, :valid_change)
  Activity = Data.define(:author, :event, :item_type, :count, :items, :at)

  def initialize(scope = :itself.to_proc)
    @scope = scope
  end

  def documents_queue
    @documents_queue ||= queue(OperatorDocument.doc_pending)
  end

  def annexes_queue
    @annexes_queue ||= queue(OperatorDocumentAnnex.doc_pending)
  end

  def expiring_documents
    @expiring_documents ||= begin
      from = Time.zone.today
      to = from + RECENT
      by_date = @scope.call(OperatorDocument.doc_valid).where(expire_date: from..to).group(:expire_date).count
      peak_date, peak_count = by_date.max_by { |date, count| [count, -date.jd] }
      Expiring.new(count: by_date.values.sum, peak_date:, peak_count:, from:, to:)
    end
  end

  def observation_counts
    @observation_counts ||= @scope.call(Observation).group(:validation_status).count.tap { it.default = 0 }
  end

  def pending_documents
    @scope.call(OperatorDocument.doc_pending)
      .includes(:fmu, :required_operator_document, operator: {country: :translations})
      .order(updated_at: :desc)
      .limit(LIST_SIZE)
  end

  # Accounts, producers and monitors waiting for activation. Accounts signed in before were deactivated, not new.
  def registrations(classes)
    relations = {
      User => User.inactive.where(sign_in_count: 0).includes(:user_permission, :operator, :observer, country: :translations),
      Operator => Operator.inactive.includes(country: :translations),
      Observer => Observer.inactive.includes(countries: :translations)
    }
    relations.slice(*classes).values
      .flat_map { @scope.call(it).order(created_at: :desc).limit(LIST_SIZE).to_a }
      .sort_by(&:created_at).last(LIST_SIZE).reverse
  end

  def documents_by_country
    statistics = @scope.call(OperatorDocumentStatistic)
      .where(country: Country.active, required_operator_document_group_id: nil, fmu_forest_type: nil, document_type: nil)
      .where(date: RECENT.ago.to_date..)
      .includes(country: :translations)
      .order(:date)

    statistics.group_by(&:country).map { |country, rows|
      counts = DOCUMENT_STATUSES.index_with { rows.last.public_send(:"#{it}_count") }
      CountryDocuments.new(country:, counts:, total: counts.values.sum, valid_change: rows.last.valid_count - rows.first.valid_count)
    }.sort_by { it.country.name }
  end

  # Changes of one author to the same kind of records on one day count as one activity
  def recent_activity
    groups = PaperTrail::Version.select(:id, :item_type, :item_id, :event, :whodunnit, :created_at)
      .where.not("item_type LIKE '%::Translation'")
      .order(id: :desc).limit(ACTIVITY_VERSIONS)
      .group_by { [it.created_at.to_date, it.whodunnit, it.item_type, it.event] }
      .first(LIST_SIZE)
      .map { |_, versions| versions.uniq(&:item_id) }
    authors = User.includes(:user_permission, :operator, :observer).where(id: groups.map { it.first.whodunnit }.grep(/\A\d+\z/)).index_by { it.id.to_s }
    shown = groups.flat_map { it.first(ACTIVITY_ITEMS) }
    preload shown, :item
    preload shown.map(&:item).grep(OperatorDocument), :required_operator_document

    groups.map do |versions|
      latest = versions.first
      Activity.new(
        author: authors[latest.whodunnit] || latest.whodunnit, event: latest.event, item_type: latest.item_type,
        count: versions.size, items: versions.first(ACTIVITY_ITEMS).filter_map(&:item), at: latest.created_at
      )
    end
  end

  private

  def preload(records, association)
    ActiveRecord::Associations::Preloader.new(records: records, associations: association).call
  end

  def queue(relation)
    relation = @scope.call(relation)
    Queue.new(count: relation.count, recent: relation.where(updated_at: RECENT.ago..).count)
  end
end
