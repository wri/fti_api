# frozen_string_literal: true

ActiveAdmin.register OperatorDocumentHistory do
  extend BackRedirectable

  menu false
  config.order_clause

  scope -> { I18n.t("active_admin.operator_documents_page.with_deleted") }, :with_deleted, default: true

  actions :index, :show

  csv do
    column I18n.t("active_admin.required_operator_document_page.exists") do |o|
      o.deleted_at.nil? && o.required_operator_document.deleted_at.nil?
    end
    column :status
    column :id
    column :operator_document_updated_at
    column :operator_document do |o|
      o.operator_document&.required_operator_document&.name
    end
    column I18n.t("activerecord.models.country.one") do |o|
      o.required_operator_document.country&.name
    end
    column :Type do |o|
      if o.required_operator_document.present?
        (o.required_operator_document.type == "RequiredOperatorDocumentFmu") ? "Fmu" : "Operator"
      else
        RequiredOperatorDocument.unscoped.find(o.required_operator_document_id).type
      end
    end
    column :operator do |o|
      o.operator&.name
    end
    column :fmu do |o|
      o.fmu&.name
    end
    column I18n.t("active_admin.operator_documents_page.legal_category") do |o|
      if o.required_operator_document.present?
        o.required_operator_document.required_operator_document_group.name
      else
        RequiredOperatorDocument.unscoped.find(o.required_operator_document_id).required_operator_document_group.name
      end
    end
    column :user do |o|
      o.user&.name
    end
    column :expire_date
    column :start_date
    column :operator_document_created_at
    column :uploaded_by
    column :attachment do |o|
      o&.document_file&.attachment&.filename
    end
    column I18n.t("active_admin.operator_documents_page.annexes") do |o|
      links = []
      o.operator_document_annexes.each { |a| links << a.name }
      safe_join(links, ", ")
    end
    column :admin_comment
    column :reason
    column :response_date
  end

  column_picker

  index do
    column :public
    tag_column :status, &:detailed_status
    column :id
    column :admin_comment
    column :operator_document do |od|
      if od.operator_document.present?
        link_to od.operator_document&.required_operator_document&.name, admin_operator_document_path(od.operator_document&.id)
      else
        od.operator_document&.required_operator_document&.name
      end
    end
    column :operator_document_updated_at
    column I18n.t("activerecord.models.country.one"), class: "col-country" do |od|
      od.required_operator_document&.country
    end
    column I18n.t("activerecord.models.required_operator_document"), :required_operator_document, sortable: "required_operator_document_id", class: "col-required_operator_document" do |od|
      if od.required_operator_document.present?
        link_to od.required_operator_document.name, admin_required_operator_document_path(od.required_operator_document)
      else
        RequiredOperatorDocument.unscoped.find(od.required_operator_document_id).name
      end
    end
    column(:type, sortable: false) { |od| OperatorDocumentHistory.type_label(od.type) }
    column :operator, sortable: false
    column :fmu, sortable: false
    column I18n.t("active_admin.operator_documents_page.legal_category"), class: "col-legal_category" do |od|
      if od.required_operator_document.present?
        od.required_operator_document.required_operator_document_group.name
      else
        RequiredOperatorDocument.unscoped.find(od.required_operator_document_id).required_operator_document_group.name
      end
    end
    column :user, sortable: false
    column :expire_date
    column :start_date
    column :operator_document_created_at
    column :deleted_at
    column :uploaded_by
    column :source
    column I18n.t("active_admin.operator_documents_page.attachment"), class: "col-attachment" do |od|
      if od&.document_file&.attachment
        link_to od.document_file.attachment.identifier, od.document_file.attachment.url
      end
    end
    column I18n.t("active_admin.operator_documents_page.annexes"), class: "col-annexes" do |od|
      links = []
      od.operator_document_annexes.each { |a| links << link_to(a.id, admin_operator_document_annex_path(a)) }
      safe_join(links, ", ")
    end
    column :reason
    column :response_date
    actions
  end

  filter :public
  filter :id
  filter :required_operator_document_country_id, primary: true,
    label: proc { I18n.t("activerecord.models.country.one") },
    as: :select,
    collection: -> { limit_to_access_countries(Country.joins(:required_operator_documents).by_name_asc.distinct) }
  filter :operator_document_id_eq, label: proc { I18n.t("active_admin.operator_documents_page.operator_document_id") }
  filter :required_operator_document_contract_signature_eq,
    label: proc { RequiredOperatorDocument.human_attribute_name(:contract_signature) },
    as: :select, collection: [[I18n.t("active_admin.status_tag.yes"), true], [I18n.t("active_admin.status_tag.no"), false]]
  filter :operator_document_required_operator_document_id_eq, primary: true,
    label: proc { I18n.t("activerecord.models.required_operator_document_group.one") },
    as: :select,
    collection: -> { limit_to_access_countries(RequiredOperatorDocument.with_generic).order(:country_id, :name).map { |r| [r.name_with_country, r.id] } }
  filter :operator, primary: true,
    label: proc { I18n.t("activerecord.models.operator") },
    as: :select,
    collection: -> { limit_to_access_countries(Operator.order(:name)) }
  filter :fmu, label: proc { I18n.t("activerecord.models.fmu.other") },
    as: :select, collection: -> { limit_to_access_countries(Fmu.order(:name)) }
  filter :status, primary: true, as: :select, collection: -> { OperatorDocumentHistory.human_enum_options(:status, database_values: true) }
  filter :type, as: :select, collection: -> { OperatorDocumentHistory.type_options }
  filter :source, as: :select, collection: -> { OperatorDocumentHistory.human_enum_options(:source, database_values: true) }
  filter :operator_document_updated_at

  dependent_filters do
    {
      required_operator_document_country_id: {
        operator_document_required_operator_document_id_eq: RequiredOperatorDocument.pluck(:country_id, :id),
        operator_id: Operator.pluck(:country_id, :id)
      },
      operator_id: {
        fmu_id: FmuOperator.where(current: true).pluck(:operator_id, :fmu_id)
      }
    }
  end

  show title: proc { "#{resource.operator.name} - #{resource.required_operator_document.name}" } do
    columns class: "d-flex" do
      column max_width: "330px" do
        panel I18n.t("active_admin.operator_documents_page.history_timeline") do
          table_for OperatorDocumentHistory.where(operator_document_id: resource.operator_document_id).order(operator_document_updated_at: :desc),
            row_class: ->(history) { (history.id == resource.id) ? "highlight" : "" } do
            column :date do |history|
              # link_to history.id, admin_operator_document_history_path(history)
              link_to history.operator_document_updated_at.to_datetime.to_fs(:long), admin_operator_document_history_path(history)
            end
            tag_column :status, &:detailed_status
          end
        end
      end
      column class: "flex-1" do
        attributes_table do
          row :id
          row :operator_document do |od|
            if od.operator_document.present?
              link_to od.operator_document&.required_operator_document&.name, admin_operator_document_path(od.operator_document&.id)
            else
              od.operator_document&.required_operator_document&.name
            end
          end
          row :public
          tag_row :status, &:detailed_status
          row(I18n.t("active_admin.operator_documents_page.reason_label"), &:reason) if resource.reason.present?
          row :admin_comment if resource.admin_comment.present?
          row :required_operator_document
          row :operator
          row :fmu, unless: resource.is_a?(OperatorDocumentCountry)
          row :uploaded_by
          row I18n.t("active_admin.operator_documents_page.attachment") do |r|
            if r.document_file.present?
              name = r.document_file.attachment.identifier
              name += " (Missing file)" if r.document_file.attachment.blank?
              link_to name, r.document_file&.attachment&.url, target: "_blank", rel: "noopener"
            elsif r.reason.present?
              r.reason
            else
              "No document or reason for not uploading provided"
            end
          end
          row :start_date
          row :expire_date
          row :operator_document_updated_at
          row :operator_document_created_at
          row :created_at
          row :updated_at
          row :deleted_at
        end

        render partial: "admin/operator_documents/annexes_table", locals: {resource: resource}
      end
    end
  end

  controller do
    def scoped_collection
      end_of_association_chain.includes(
        :required_operator_document
      )
    end
  end
end
