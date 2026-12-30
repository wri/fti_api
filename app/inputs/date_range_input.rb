# frozen_string_literal: true

# Date filters with the browser's own date fields, used by ActiveAdmin instead of its jQuery UI ones
class DateRangeInput < ActiveAdmin::Inputs::Filters::DateRangeInput
  def to_html
    input_wrapping do
      template.safe_join([
        label_html,
        date_field(gt_input_name, gt_input_placeholder),
        template.content_tag(:span, "–", class: "separator", "aria-hidden": "true"),
        date_field(lt_input_name, lt_input_placeholder)
      ])
    end
  end

  # Includes the whole chosen day, see config/initializers/ransack.rb
  def lt_input_name
    (column&.type == :datetime) ? "#{method}_lteq_datetime" : super
  end

  def input_html_options
    options[:input_html] || {}
  end

  private

  def date_field(name, range_label)
    builder.text_field(
      name,
      input_html_options_for(name, nil).merge(type: "date", "aria-label": "#{label_text}: #{range_label}")
    )
  end
end
