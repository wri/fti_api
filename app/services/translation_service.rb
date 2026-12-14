# Service that communicates with the Google Translator API (v2, authenticated with an API key)
class TranslationService
  class Error < StandardError; end

  URL = "https://translate.googleapis.com/language/translate/v2"

  # the API returns line breaks it was not given, so lines are translated separately and the layout rebuilt here
  def call(text, from, to)
    lines = text.to_s.gsub(/\r\n?/, "\n").split("\n", -1)
    translatable = lines.compact_blank
    return text if translatable.empty?

    translated = translate(translatable, from, to).map { |t| t.gsub(/\s*\n\s*/, " ").strip }

    lines.map { |line| line.present? ? translated.shift : line }.join("\n")
  end

  private

  def translate(texts, from, to)
    response = HTTP.timeout(30).retriable(tries: 4, retry_statuses: [429, 500, 503])
      .post(URL, params: {key: ENV["GOOGLE_API_KEY"]}, json: {q: texts, source: from, target: to, format: "text"})
    raise Error, "Google Translate API responded #{response.code}: #{response.body.to_s.truncate(500)}" unless response.status.success?

    JSON.parse(response.body.to_s).dig("data", "translations").pluck("translatedText")
  end
end
