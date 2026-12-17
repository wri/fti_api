# frozen_string_literal: true

class AdminGlobalSearch
  Result = Data.define(:title, :details, :path)
  Group = Data.define(:title, :results)

  LIMIT = 5
  MIN_TEXT_LENGTH = 2
  # a resource name before the ID narrows the lookup, e.g. "obs 2221"
  ID_QUERY = /\A(?:(\p{L}[\p{L}' ]*?)\s+)?#?(\d{1,9})\z/

  SOURCES = [
    {
      model: Operator,
      menu: "private_sector.producers",
      includes: {country: :translations},
      search: ->(scope, s) { s.column_match(scope, "operators.name", extra: "LOWER(operators.fa_id) = LOWER(:exact)") },
      title: ->(operator) { operator.name },
      details: ->(operator) { [operator.country&.name, operator.fa_id.presence && "FA #{operator.fa_id}"] }
    },
    {
      model: Observation,
      menu: "independent_monitoring.observations",
      includes: [{country: :translations}, {subcategory: :translations}, :operator],
      title: ->(observation) { "##{observation.id}" },
      details: ->(observation) { [observation.operator&.name, observation.subcategory&.name, observation.country&.name] }
    },
    {
      model: OperatorDocument,
      menu: "private_sector.producer_documents.producer_documents",
      includes: [:operator, :fmu, :required_operator_document],
      title: ->(document) { "##{document.id} #{document.required_operator_document&.name}" },
      details: ->(document) { [document.operator&.name, document.fmu&.name, document.class.human_enum_name(:status, document.status)] }
    },
    {
      model: Fmu,
      menu: "private_sector.settings.fmus",
      includes: {country: :translations},
      search: ->(scope, s) { s.column_match(scope, "fmus.name") },
      title: ->(fmu) { fmu.name },
      details: ->(fmu) { [fmu.country&.name] }
    },
    {
      model: Observer,
      menu: "independent_monitoring.monitors",
      search: ->(scope, s) { s.column_match(scope, "observers.name") },
      title: ->(observer) { observer.name },
      details: ->(observer) { [Observer.translated_type(observer.observer_type)] }
    },
    {
      model: User,
      menu: "user_management.users",
      includes: :user_permission,
      search: ->(scope, s) { s.user_match(scope) },
      title: ->(user) { user.name },
      details: ->(user) { [user.email, UserPermission.human_enum_name(:user_role, user.user_permission&.user_role)] }
    },
    {
      model: ObservationReport,
      menu: "independent_monitoring.reports",
      search: ->(scope, s) { s.column_match(scope, "observation_reports.title") },
      title: ->(report) { report.title },
      details: ->(report) { [report.publication_date && I18n.l(report.publication_date.to_date)] }
    },
    {
      model: Country,
      menu: "private_sector.settings.countries",
      includes: :translations,
      search: ->(scope, s) { s.translation_match(scope, Country, :name, extra: "LOWER(countries.iso) = LOWER(:exact)") },
      title: ->(country) { country.name },
      details: ->(country) { [country.iso] }
    },
    {
      model: Government,
      menu: "independent_monitoring.settings.government_entities",
      includes: [:translations, {country: :translations}],
      search: ->(scope, s) { s.translation_match(scope, Government, :government_entity) },
      title: ->(government) { government.government_entity },
      details: ->(government) { [government.country&.name] }
    }
  ].freeze

  def initialize(query, ability:)
    @query = query.to_s.strip
    @ability = ability
    if (match = ID_QUERY.match(@query))
      @queried_id = match[2].to_i
      @queried_resource = normalize(match[1]) if match[1]
    end
  end

  def groups
    return [] unless id_query? || text_query?

    SOURCES.filter_map do |source|
      next unless @ability.can?(:read, source[:model])

      records = find_records(source)
      next if records.empty?

      Group.new(
        title: I18n.t("active_admin.menu.#{source[:menu]}"),
        results: records.map { |record| build_result(source, record) }
      )
    end
  end

  def column_match(scope, column, extra: nil)
    condition = ["#{column} ILIKE :pattern", extra].compact.join(" OR ")
    scope
      .where(condition, pattern:, exact: @query)
      .order(Arel.sql(ActiveRecord::Base.sanitize_sql_array(["#{column} ILIKE ? DESC, #{column}", prefix_pattern])))
  end

  # organization accounts are titled by their producer or monitor (User#organization_name)
  def user_match(scope)
    column_match(
      scope.left_joins(:operator, :observer),
      "CONCAT_WS(' ', users.first_name, users.last_name)",
      extra: "users.name ILIKE :pattern OR users.email ILIKE :pattern OR " \
        "(users.organization_account AND (operators.name ILIKE :pattern OR observers.name ILIKE :pattern))"
    )
  end

  def translation_match(scope, model, attribute, extra: nil)
    translations = model.translation_class
    matching_ids = translations
      .where(translations.arel_table[attribute].matches(pattern))
      .select(translations.reflect_on_association(:globalized_model).foreign_key)
    matching = scope.where(id: matching_ids)
    matching = matching.or(scope.where(extra, exact: @query)) if extra
    matching.order(:id)
  end

  private

  def find_records(source)
    scope = base_scope(source[:model]).includes(source[:includes] || [])
    records = id_lookup?(source) ? scope.where(id: @queried_id).to_a : []
    records += source[:search].call(scope, self).limit(LIMIT).to_a if text_query? && source[:search]
    records.uniq.first(LIMIT)
  end

  def base_scope(model)
    model.accessible_by(@ability, :read)
  end

  def build_result(source, record)
    Result.new(
      title: source[:title].call(record).presence || "##{record.id}",
      details: Array(source[:details].call(record)).compact_blank.join(" · "),
      path: admin_resource(source[:model]).route_instance_path(record)
    )
  end

  def admin_resource(model)
    ActiveAdmin.application.namespaces[:admin].resource_for(model)
  end

  def id_query?
    !@queried_id.nil?
  end

  # matches a word start in the menu name, in the admin's language or English
  def id_lookup?(source)
    return false unless id_query?
    return true unless @queried_resource

    [I18n.locale, :en].uniq.any? do |locale|
      menu_name = normalize(I18n.t("active_admin.menu.#{source[:menu]}", locale:))
      menu_name.match?(/(?:\A|\s)#{Regexp.escape(@queried_resource)}/)
    end
  end

  def normalize(text)
    I18n.transliterate(text).downcase.squish
  end

  def text_query?
    @query.length >= MIN_TEXT_LENGTH
  end

  def pattern
    "%#{ActiveRecord::Base.sanitize_sql_like(@query)}%"
  end

  def prefix_pattern
    "#{ActiveRecord::Base.sanitize_sql_like(@query)}%"
  end
end
