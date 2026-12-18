unless Rails.env.development? || Rails.env.e2e?
  $stdout.puts "Seeding is only allowed in development or e2e environment"
  return
end
# # sh "bin/rails db:fixtures:load FIXTURES_PATH=db/fixtures"
require "active_record/fixtures"

fixtures_dir = File.join(Rails.root, "db", "fixtures")
fixture_files = Dir["#{fixtures_dir}/**/*.yml"].pluck((fixtures_dir.size + 1)..-5)

$stdout.puts "Loading fixtures..."
ActiveRecord::FixtureSet.create_fixtures(fixtures_dir, fixture_files)

sample_pdf_file = "data:application/pdf;base64,#{Base64.encode64(File.read(File.join(Rails.root, "spec", "support", "files", "doc.pdf")))}"
sample_image1 = "data:image/jpeg;base64,#{Base64.encode64(File.read(File.join(Rails.root, "spec", "support", "files", "sample1.jpg")))}"
sample_image2 = "data:image/jpeg;base64,#{Base64.encode64(File.read(File.join(Rails.root, "spec", "support", "files", "sample2.jpg")))}"
sample_image3 = "data:image/jpeg;base64,#{Base64.encode64(File.read(File.join(Rails.root, "spec", "support", "files", "sample3.jpg")))}"

$stdout.puts "Creating test users..."

common_fields = {password: "Supersecret1", password_confirmation: "Supersecret1", locale: :en, last_name: "User"}
admin = User.create_with(**common_fields, first_name: "Admin").find_or_create_by!(email: "admin@example.com") do |user|
  user.build_user_permission(user_role: "admin")
end
staff = User.create_with(**common_fields, first_name: "Staff").find_or_create_by!(email: "staff@example.com") do |user|
  user.build_user_permission(user_role: "staff", permission_sets: %w[observations_qa private_sector])
end
User.create_with(**common_fields, first_name: "User").find_or_create_by(email: "user@example.com") do |user|
  user.build_user_permission(user_role: "user")
end
holding = User.create_with(**common_fields, first_name: "Holding").find_or_create_by(email: "holding@example.com") do |user|
  user.build_user_permission(user_role: "holding")
end
operator = User.create_with(**common_fields, first_name: "Operator").find_or_create_by(email: "operator@example.com") do |user|
  user.build_user_permission(user_role: "operator")
end
government = User.create_with(**common_fields, first_name: "Government").find_or_create_by(email: "gov@example.com") do |user|
  user.build_user_permission(user_role: "government")
end
ngo = User.create_with(**common_fields, first_name: "NGO").find_or_create_by(email: "ngo@example.com") do |user|
  user.build_user_permission(user_role: "ngo")
end
ngo_manager = User.create_with(**common_fields, first_name: "NGO", last_name: "Manager").find_or_create_by(email: "ngo_manager@example.com") do |user|
  user.build_user_permission(user_role: "ngo_manager")
end
ngo_reviewer = User.create_with(**common_fields, first_name: "NGO", last_name: "Reviewer").find_or_create_by(email: "ngo_reviewer@example.com") do |user|
  user.build_user_permission(user_role: "ngo_manager")
end

$stdout.puts "Connecting users with test data..."

cameroon = Country.find_by!(name: "Cameroon")
congo = Country.find_by!(name: "Congo")
ifo = Operator.find_by!(slug: "ifo-interholco")
ogf = Observer.find_by!(name: "OGF")
ocean = Observer.find_by!(name: "OCEAN")
foder = Observer.find_by!(name: "FODER")

holding.update!(holding: Holding.first)
operator.update!(operator: ifo)
ngo.update!(observer: ogf)

ngo_manager.update!(observer: ogf)
ngo_reviewer.update!(observer: ocean, qc1_observers: [ogf, foder])
ngo_reviewer.update!(observer: ocean, qc2_observers: [ogf, foder])
government.update!(country: cameroon)
admin.update!(document_notification_countries: [cameroon, congo])
staff.update!(document_notification_countries: [cameroon])
staff.user_permission.update!(access_country_ids: [cameroon.id])

Observer.find_each { |o| o.update!(responsible_qc2: admin) }
# document files are missing from public/uploads too, and annex file names are derived from them, so do these first
DocumentFile.find_each do |document_file|
  document_file.update!(attachment: sample_pdf_file) if document_file.attachment.blank?
end
# annex has validation on attachment, so give a sample file to the ones whose file is not in public/uploads
OperatorDocumentAnnex.find_each do |annex|
  annex.attachment = sample_pdf_file if annex.attachment.blank?
  annex.update!(user: operator)
end

$stdout.puts "Syncing test data..."

# observation report has validation on attachment, so to not fail some e2e specs make sure all reports has some attachments
ObservationReport.find_each do |report|
  if report.attachment.blank?
    report.remove_attachment!
    report.skip_observers_sync = true
    report.save!(validate: false)
    report.update!(attachment: sample_pdf_file)
  end
end
Rake::Task["sync:ranking"].invoke
Operator.find_each { |o| ScoreOperatorDocument.recalculate!(o) }

# for now, let's add 3 newsletters here
# TODO: move it to fixtures with better data later
Newsletter.create!(
  title: "Open Timber Portal Newsletter 1",
  date: Date.new(2018, 11, 1),
  short_description: "Welcome to first edition of the Open Timber Portal newsletter! The Open Timber Portal is now live in the Republic of Congo (ROC)and the Democratic Republic of Congo (DRC) with more than 200 corporate documents and 200 observations uploaded. Recently, our team has expanded to accelerate the data collection and quality control processes.",
  attachment: sample_pdf_file,
  image: sample_image1
)
Newsletter.create!(
  title: "Newsletter number two. This title is a little longer",
  date: Date.new(2022, 10, 1),
  short_description: "This is the second newsletter. Here is a short description of it. It is very short.",
  attachment: sample_pdf_file,
  image: sample_image2
)
Newsletter.create!(
  title: "Newsletter number three",
  date: Date.new(2023, 10, 1),
  short_description: "This is the third newsletter. Here is a short description of it. It is very short.",
  attachment: sample_pdf_file,
  image: sample_image3
)
