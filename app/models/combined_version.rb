# frozen_string_literal: true

# Wraps one logical "change event" which may consist of a parent model version,
# one or more translation versions and an Fmu geometry version — grouped by the same
# author within a short time window. Used in the version history UI instead of raw
# PaperTrail versions so that translation-only and geometry-only changes are visible
# alongside model changes.
class CombinedVersion
  GROUPING_WINDOW_SECONDS = 10

  # Entry 0 when history starts after the record was created, standing in for the create version:
  # previewing it shows the record before its oldest recorded change. Not a stored version.
  class BeforeHistory
    attr_accessor :previous, :next

    def id = nil
    def event = nil
    def created_at = nil
    def whodunnit = nil
    def changeset = {}
    def grouped_changeset = {plain: {}, translated: {}}
    def before_history? = true
  end

  attr_reader :parent_version, :translation_versions, :geometry_version
  attr_accessor :previous, :next # set by build_for to link adjacent combined versions

  def self.build_for(record)
    all_versions = (record.versions.to_a + translation_versions_for(record) + geometry_versions_for(record)).sort_by(&:created_at)

    combined = group(all_versions)
    combined.unshift(BeforeHistory.new) unless combined.empty? || combined.first.creates_record?
    combined.each_cons(2) do |a, b|
      b.previous = a
      a.next = b
    end

    combined
  end

  def self.translation_versions_for(record)
    return [] unless record.class.respond_to?(:translation_class)
    return [] if record.translation_ids.empty?

    # the class translations are saved with: Globalize gives an STI subclass a translation_class of its own, unused and unversioned
    PaperTrail::Version.where(
      item_type: record.class.reflect_on_association(:translations).klass.name,
      item_id: record.translation_ids
    ).to_a
  end

  def self.geometry_versions_for(record)
    record.try(:fmu_geometry)&.versions.to_a
  end

  # Only the latest entry absorbs: joining an earlier one past another author's entry would misorder the changes.
  def self.group(versions)
    versions.each.with_object([]) do |version, combined|
      combined.last&.can_absorb?(version) ? combined.last.add(version) : combined << new(version)
    end
  end

  def initialize(first_version)
    @parent_version = nil
    @translation_versions = []
    @geometry_version = nil
    add(first_version)
  end

  def add(version)
    if translation_version?(version)
      @translation_versions << version
    elsif geometry_version?(version)
      @geometry_version = version
    else
      @parent_version = version
    end
  end

  def can_absorb?(version)
    return false if geometry_version?(version) && geometry_version
    return false if !translation_version?(version) && !geometry_version?(version) && parent_version

    whodunnit == version.whodunnit &&
      (created_at - version.created_at).abs <= GROUPING_WINDOW_SECONDS
  end

  delegate :id, :created_at, :whodunnit, to: :primary_version

  def event
    parent_version&.event || geometry_version&.event || translation_versions.first&.event
  end

  def changeset
    parent_cs = (parent_version&.changeset || {}).merge(geometry_version&.changeset&.slice("geojson") || {})
    translation_cs = translation_versions.each_with_object({}) do |v, h|
      # create events have locale in changeset; update/destroy don't (it never changes),
      # so fall back to reify which parses v.object without a DB query.
      # that is super weird but ok
      locale = v.changeset["locale"]&.last || v.reify&.locale
      next unless locale
      v.changeset.except("created_at", "updated_at", "id", "locale").each do |field, changes|
        next if field.end_with?("_id")
        if field.include?("translated_from")
          h[field] = changes
        else
          h["#{field} (#{locale})"] = changes
        end
      end
    end
    parent_cs
      .merge(translation_cs)
      .except("created_at", "updated_at", "id")
      .reject { |_, (old, new)| old.to_s == new.to_s }
  end

  # Returns { plain: { field => [old, new] }, translated: { field => { locale => [old, new] } } }
  def grouped_changeset
    plain = {}
    translated = {}
    changeset.each do |field, vals|
      if (m = field.match(/\A(.+) \((\w[\w-]*)\)\z/))
        (translated[m[1]] ||= {})[m[2]] = vals
      else
        plain[field] = vals
      end
    end
    {plain: plain, translated: translated}
  end

  def translation_only?
    parent_version.nil?
  end

  def creates_record?
    parent_version&.event == "create"
  end

  def before_history? = false

  # Restores the record to the state it was in just BEFORE this combined version
  # (i.e. the state AFTER the previous combined version — matching PaperTrail's
  # reify semantics so the existing prev/next navigation in the UI still works).
  def reify(record)
    # translation/geometry-only change: the parent is as its next version found it, or as it is now
    source_version = parent_version || PaperTrail::Version
      .where(item_type: record.class.base_class.name, item_id: record.id)
      .where("created_at > ?", created_at)
      .order(:created_at, :id)
      .first
    # copied first: reify adds the attributes missing from the version to its object, as nil
    stored_object = source_version&.object.to_h.dup
    resource = source_version&.reify
    # a fresh copy rather than dup: a dup is a new record, so its associations would not load
    resource ||= record.class.unscoped.find(record.id) unless parent_version

    reify_translations!(resource, record, stored_object.to_h)
    reify_geometry!(resource, record)
    resource.id ||= record.id
    resource
  end

  private

  def primary_version
    parent_version || geometry_version || translation_versions.first
  end

  def translation_version?(version)
    version.item_type.end_with?("::Translation")
  end

  def geometry_version?(version)
    version.item_type == "FmuGeometry"
  end

  # Assigns the association target in memory only: `resource.fmu_geometry =` would save and replace the live row.
  def reify_geometry!(resource, record)
    live = record.try(:fmu_geometry)
    return unless live

    version = geometry_version || live.versions.where("created_at > ?", created_at).reorder(:created_at, :id).first
    resource.association(:fmu_geometry).target = version ? version.reify(dup: true)&.compute_generated_columns : live
  end

  # Like the geometry: the state before this version is what the translation's next version started from.
  # A translated attribute the parent version still holds dates from before the attribute's translation history
  # (paper_trail:strip_translated_attributes keeps those); later ones come from translation versions.
  def reify_translations!(resource, record, stored_object)
    return unless record.class.respond_to?(:translation_class)

    attribute_names = record.class.translated_attribute_names.map(&:to_s)
    stored = stored_object.slice(*attribute_names)
    # reify sets attributes missing from the version to nil, translated ones too, and Globalize would serve those
    resource.globalize.reset
    record.translations.each do |translation|
      version = translation_versions.select { |v| v.item_id == translation.id }.min_by { |v| [v.created_at, v.id] } ||
        PaperTrail::Version.where(item_type: translation.class.name, item_id: translation.id)
          .where("created_at > ?", created_at).order(:created_at, :id).first
      # no version since: unchanged; a create version: the translation did not exist yet
      state = version ? version.reify : translation
      values = state ? state.attributes.slice(*attribute_names) : attribute_names.index_with(nil)
      resource.translation_for(translation.locale.to_sym).assign_attributes(values)
    end
    stored.each { |name, value| resource.public_send(:"#{name}=", value) }
  end
end
