# == Schema Information
#
# Table name: page_sections
#
#  id         :bigint           not null, primary key
#  page_id    :bigint           not null
#  position   :integer          not null
#  code       :string
#  created_at :datetime         not null
#  updated_at :datetime         not null
#  title      :string
#  body       :text
#
FactoryBot.define do
  factory :page_section do
    page
    title { "Section title" }
    body { "<p>Section body</p>" }
  end
end
