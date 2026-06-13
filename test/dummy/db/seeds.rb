# frozen_string_literal: true

# Seeds for the dummy host app. Gives the engine something to render at
# /backstage/newsletters during local development. Idempotent — safe to run
# repeatedly (`bin/rails db:seed`).

# --- Recipients --------------------------------------------------------------
# Active users resolve into recipient lists; the `deleted-%` address is
# excluded by User.active, mirroring the production anonymization contract.
recipients = %w[alice@example.com bob@example.com carol@example.com dave@example.com]
recipients.each { |email| User.find_or_create_by!(email_address: email) }
User.find_or_create_by!(email_address: "deleted-anon-0001@example.com")

puts "Users: #{User.count} (#{User.active.count} active)"

# --- Newsletters -------------------------------------------------------------
# One per interesting state so the index, badges, filter pills, and action
# buttons all have something to show. Keyed by subject for idempotency.
def seed_newsletter!(subject, body:, **attrs)
  MaquinaNewsletters::Newsletter.find_or_create_by!(subject: subject) do |n|
    n.body = body
    attrs.each { |k, v| n.public_send("#{k}=", v) }
  end
end

seed_newsletter! "Welcome to the newsletter",
  body: "<h1>Hello!</h1><p>Thanks for subscribing. This is a <strong>draft</strong>.</p>"

seed_newsletter! "Product update — ready to review",
  body: "<h1>What's new</h1><p>Reviewed and approved, ready to schedule.</p>",
  status: "approved"

seed_newsletter! "Monthly digest — June",
  body: "<h1>June digest</h1><p>Scheduled to go out soon, in batches.</p>",
  status: "scheduled", scheduled_at: 1.day.from_now, batch_size: 2

seed_newsletter! "Launch announcement",
  body: "<h1>We launched!</h1><p>This one already went out to everyone.</p>",
  status: "sent", scheduled_at: 3.days.ago, sent_at: 3.days.ago, batch_size: 0,
  recipients_count: User.active.count

puts "Newsletters: #{MaquinaNewsletters::Newsletter.count}"
MaquinaNewsletters::Newsletter::STATUSES.each do |s|
  count = MaquinaNewsletters::Newsletter.where(status: s).count
  puts "  #{s}: #{count}" if count.positive?
end
