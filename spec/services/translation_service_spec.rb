require "rails_helper"

RSpec.describe TranslationService do
  subject(:service) { described_class.new }

  before do
    allow(ENV).to receive(:[]).and_call_original
    allow(ENV).to receive(:[]).with("GOOGLE_API_KEY").and_return("api-key")
  end

  def stub_translate(texts, translations)
    stub_request(:post, described_class::URL)
      .with(query: {key: "api-key"}, body: {q: texts, source: "en", target: "fr", format: "text"}.to_json)
      .to_return(headers: {"Content-Type" => "application/json"},
        body: {data: {translations: translations.map { |t| {translatedText: t} }}}.to_json)
  end

  it "translates lines separately and keeps the layout" do
    stub_translate(["Hello", "World"], ["Bonjour", "Le\nmonde "])

    expect(service.call("Hello\r\n\nWorld", :en, :fr)).to eq("Bonjour\n\nLe monde")
  end

  it "does not call the API for blank text" do
    expect(service.call(" \n", :en, :fr)).to eq(" \n")
  end

  it "raises with the API error" do
    stub_request(:post, described_class::URL).with(query: {key: "api-key"})
      .to_return(status: 400, body: '{"error":{"message":"API key not valid"}}')

    expect { service.call("Hello", :en, :fr) }.to raise_error(TranslationService::Error, /400.*API key not valid/)
  end
end
