source "https://rubygems.org"

# Specify your gem's dependencies in maquina_newsletters.gemspec.
gemspec

gem "puma"

gem "sqlite3"

gem "propshaft"

# Frontend stack for the dummy host app (NOT engine deps — these belong in the
# host app in production). Installed so the dummy app renders the real
# maquina_components UI.
gem "tailwindcss-rails"
gem "importmap-rails"
gem "turbo-rails"
gem "stimulus-rails"
gem "maquina-components", path: "../maquina_components"

# Preview outbound mail in the browser during dummy-app development instead of
# actually sending it.
gem "letter_opener", group: :development

# Omakase Ruby styling [https://github.com/rails/rubocop-rails-omakase/]
gem "rubocop-rails-omakase", require: false

# Start debugger with binding.b [https://github.com/ruby/debug]
# gem "debug", ">= 1.0.0"
