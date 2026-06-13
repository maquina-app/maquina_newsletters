require "rails/engine"

module MaquinaNewsletters
  class Engine < ::Rails::Engine
    isolate_namespace MaquinaNewsletters

    # Expose the engine's URL helpers (`maquina_newsletters_*_path`) to
    # the host app and its views. Without this, route helpers defined
    # inside the engine are not available in the host's view context,
    # causing `undefined method 'maquina_newsletters_newsletters_path'`
    # errors when rendering engine views.
    initializer "maquina_newsletters.url_helpers" do |app|
      # Force the engine routes to load by accessing them once. This
      # registers the helpers in the host's route set.
      MaquinaNewsletters::Engine.routes.url_helpers
    end

    # NOTE: No manual migration registration is needed. A mounted Rails engine
    # is automatically included in `Rails.application.migration_railties`, so the
    # host app's `db:migrate` (and the dummy app's, when run from the engine
    # root) already discovers the engine's db/migrate/ directory. Re-appending it
    # to `app.config.paths["db/migrate"]` registers the path twice and triggers
    # `ActiveRecord::DuplicateMigrationNameError`. Host apps that prefer to copy
    # the migrations into their own db/migrate/ can run
    # `bin/rails railties:install:migrations`.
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
