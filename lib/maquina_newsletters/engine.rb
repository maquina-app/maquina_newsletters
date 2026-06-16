require "rails/engine"

module MaquinaNewsletters
  class Engine < ::Rails::Engine
    isolate_namespace MaquinaNewsletters

    # Expose the engine's URL helpers (`maquina_newsletters_*_path`) to
    # the host app and its views. Without this, route helpers defined
    # inside the engine are not available in the host's view context,
    # causing `undefined method 'maquina_newsletters_newsletters_path'`
    # errors when rendering engine views.
    initializer "maquina_newsletters.url_helpers" do
      # Force the engine routes to load by accessing them once. This
      # registers the helpers in the host's route set.
      MaquinaNewsletters::Engine.routes.url_helpers
    end

    # NOTE: Do NOT manually register the engine's migrations path. Host apps
    # install the engine's migrations into their own db/migrate/ by running
    # `bin/rails railties:install:migrations`, then run `db:migrate`. Re-appending
    # db/migrate/ to `app.config.paths["db/migrate"]` registers the path twice and
    # triggers `ActiveRecord::DuplicateMigrationNameError`.
    #
    # The engine's app/* directories (controllers, mailers, models, jobs) are
    # already autoloaded and eager-loaded by Rails::Engine by default, so no
    # explicit autoload_paths/eager_load_paths entries are needed either.

    # Generators
    config.generators do |g|
      g.test_framework :minitest, fixture: true
      g.fixture_replacement nil
      g.factory_bot false
    end
  end
end
