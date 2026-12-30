# frozen_string_literal: true

# Until annotaterb is fixed: skip the translations foreign key of STI subclasses, derived from
# the table (contributor_id) like annotate did, not from the class name (donor_id)
module AnnotateRbTranslationForeignKey
  def ignored_translation_table_columns
    super - [@klass.name.foreign_key.to_sym] + [@klass.table_name.singularize.foreign_key.to_sym]
  end
end

AnnotateRb::ModelAnnotator::ModelWrapper.prepend(AnnotateRbTranslationForeignKey)
