# frozen_string_literal: true

module V1
  class FmuResource < BaseResource
    include CacheableByLocale
    caching
    paginator :none

    attributes :name, :geojson, :forest_type,
      :certification_fsc, :certification_pefc, :certification_olb,
      :certification_pafc, :certification_fsc_cw, :certification_tlv,
      :certification_ls, :certification_pbn

    has_one :country
    has_one :operator, foreign_key_on: :related

    filters :country, :free, :certification, :operator

    filter :certification, apply: ->(records, value, _options) {
      values = value.select { |c| %w[fsc pefc olb pafc pbn fsc_cw tlv ls].include? c }
      return records unless values.any?

      certifications = []
      values.each do |v|
        certifications << "certification_#{v} = true"
      end

      records = records.where(certifications.join(" OR ")).distinct

      records
    }

    filter :free, apply: ->(records, value, _options) {
      records = records.filter_by_free

      records
    }

    filter :observer_id, apply: ->(records, value, _options) {
      records.where(
        id: Observation.own_with_inactive(value[0].to_i).select(:fmu_id).distinct.select(:fmu_id)
      )
    }

    # JR's cached lookups pass no fields, so the requested ones come from the context; lookups with no context only need ids
    def self.apply_includes(records, options = {})
      result = super
      return result unless result.respond_to?(:includes) && geojson_requested?(options[:context])

      result.includes(:fmu_geometry)
    end

    def self.geojson_requested?(context)
      return false if context.nil?

      fields = context[:fields]&.[](:fmus)
      fields.nil? || fields.to_s.split(",").map(&:strip).include?("geojson")
    end
  end
end
