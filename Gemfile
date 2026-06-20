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
gem "maquina-components", "~> 0.4"

# Rich-text editor for the newsletter body. Lexxy (Basecamp's Lexical-based
# Action Text editor) is the default editor from engine v1.5; it auto-registers
# as `config.action_text.editor = :lexxy` on Rails 8.1+. Like the rest of this
# block it's a HOST concern, not a gemspec dependency — a host on v1.0 can stay
# on Trix instead. (Currently an early beta, hence the exact pin.)
gem "lexxy", "0.9.19.alpha.3"

# Background job backend for the dummy app so scheduled sends (ActiveJob
# wait_until jobs) actually run in development. A host app picks its own adapter.
gem "solid_queue"

# Active Storage image variants: Trix-uploaded images render through
# blob.representation in the host's active_storage/blobs/_blob partial, which
# needs a variant processor + a system image library (libvips by default, or
# ImageMagick). Without it the representation endpoint 500s. Belongs to the host
# app in production; here it lets the dummy app display newsletter images.
# image_processing 2.0 made ruby-vips/mini_magick soft dependencies, so the
# processor must be declared explicitly. require: false keeps it lazy-loaded
# (FFI binds libvips only when a variant is processed) so boot — and CI without
# the libvips system lib — stays green.
gem "image_processing", "~> 2.0"
gem "ruby-vips", require: false

# Preview outbound mail in the browser during dummy-app development instead of
# actually sending it.
gem "letter_opener", group: :development

# Start debugger with binding.b [https://github.com/ruby/debug]
# gem "debug", ">= 1.0.0"
