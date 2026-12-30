# frozen_string_literal: true

class ScoreOperatorDocumentDecorator < BaseDecorator
  def document_history_link
    h.link_to "Documents", admin_operator_document_histories_path(
      q: {
        operator_document_updated_at_lteq_datetime: model.date,
        required_operator_document_contract_signature_eq: false,
        operator_id_eq: model.operator_id
      }
    )
  end

  def private_summary_diff(prev_score)
    summary_diff(model.summary_private, prev_score&.summary_private)
  end

  def public_summary_diff(prev_score)
    summary_diff(model.summary_public, prev_score&.summary_public)
  end

  private

  # Only the statuses that changed since the previous score, all of them for the first score
  def summary_diff(current, prev)
    return helpers.safe_join(current.map { |status, count| "#{status_label(status)} #{count}" }, ", ") if prev.blank?

    changes = current.filter_map do |status, count|
      diff = count - prev[status].to_i
      next if diff.zero?

      text = "#{status_label(status)} #{count} (#{"+" if diff.positive?}#{diff})"
      helpers.tag.span(text, style: "color: #{diff.positive? ? "green" : "red"}")
    end
    changes.any? ? helpers.safe_join(changes, ", ") : "–"
  end

  def status_label(status)
    OperatorDocument.human_enum_name(:status, status)
  end

  def helpers
    ApplicationController.helpers
  end
end
