require_relative "boot"

require "rails/all"

# Require the gems listed in Gemfile, including any gems
# you've limited to :test, :development, or :production. Because the engine's
# root Gemfile declares the engine via `gemspec`, this also requires
# "maquina_newsletters", loading the engine and its lib/ code. No manual
# (machine-specific) require of the engine is needed.
Bundler.require(*Rails.groups)

module Dummy
  class Application < Rails::Application
    config.load_defaults Rails::VERSION::STRING.to_f

    # Use the Rails default (true) so all helpers — the maquina_components
    # gem's MaquinaComponents::*Helper modules (IconsHelper, TableHelper,
    # ToggleGroupHelper, PaginationHelper, …) and the engine's own
    # MaquinaNewsletters::ApplicationHelper — are auto-included in views.
    config.action_controller.include_all_helpers = true

    # Please, add to the `ignore` list any other `lib` subdirectories that do
    # not contain `.rb` files, or that should not be reloaded or eager loaded.
    # Common ones are `templates`, `generators`, or `middleware`, for example.
    config.autoload_lib(ignore: %w[assets tasks])

    # Configuration for the application, engines, and railties goes here.
    #
    # These settings can be overridden in specific environments using the files
    # in config/environments, which are processed later.
    #
    # config.time_zone = "Central Time (US & Canada)"
    # config.eager_load_paths << Rails.root.join("extras")
  end
end
