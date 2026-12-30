require "rails_helper"

RSpec.describe ScoreOperatorDocumentDecorator do
  before :all do
    travel_to 2.days.ago do
      country = create(:country)
      @operator = create(:operator, country: country, fa_id: "FA_ID")
      create_list(:required_operator_document_country, 3, country: country)
    end

    @operator.operator_documents.first.update!(status: "doc_valid", document_file: create(:document_file), start_date: Time.zone.today)
    @operator.operator_documents.second.update!(status: "doc_pending", reason: "reason")
  end

  let(:scores) { ScoreOperatorDocument.where(operator_id: @operator.id).order(:date) }
  let(:last_score) { scores[-1] }
  let(:prev_score) { scores[-2] }

  subject { ScoreOperatorDocumentDecorator.new(last_score) }

  describe "#document_history_link" do
    it "links to the documents of the producer up to the score date" do
      link = ScoreOperatorDocumentDecorator.new(last_score, ApplicationController.helpers).document_history_link
      query = Rack::Utils.parse_nested_query(URI(Capybara.string(link).find("a")[:href]).query)["q"]
      history = OperatorDocumentHistory.ransack(query)

      expect(history.conditions.map(&:key)).to contain_exactly(
        "operator_document_updated_at_lteq_datetime", "required_operator_document_contract_signature_eq", "operator_id_eq"
      )
    end
  end

  describe "#private_summary_diff" do
    it "shows valid private diff" do
      expect(subject.private_summary_diff(prev_score)).to match_snapshot("decorators/sod_decorator_private_diff", format: :text)
    end
  end

  describe "#public_summary_diff" do
    it "shows valid public diff" do
      expect(subject.public_summary_diff(prev_score)).to match_snapshot("decorators/sod_decorator_public_diff", format: :text)
    end

    it "shows all statuses when there is no previous score" do
      expect(subject.public_summary_diff(nil)).to eq("Valid 1, Expired 0, Not provided 2, Not required 0")
    end

    it "shows a dash when nothing changed" do
      expect(subject.public_summary_diff(last_score)).to eq("–")
    end
  end
end
