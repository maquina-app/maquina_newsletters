# frozen_string_literal: true

# 1. Set test env
ENV["RAILS_ENV"] = "test"

# 2. Boot the dummy Rails app — this is the standard engine pattern.
#    Booting the dummy environment runs Bundler.require, which loads the
#    engine (declared via `gemspec` in the root Gemfile) and all of its lib/
#    code, so the Configuration class and friends are already available.
require_relative "dummy/config/environment"

# 3. Load test helpers
require "rails/test_help"

# 4. Filter framework backtraces so errors focus on your engine
Minitest.backtrace_filter = Minitest::BacktraceFilter.new

# 5. Engine fixture paths (engine's own fixtures + dummy app's fixtures)
if ActiveSupport::TestCase.respond_to?(:fixture_paths=)
  ActiveSupport::TestCase.fixture_paths << File.expand_path("fixtures", __dir__)
  ActionDispatch::IntegrationTest.fixture_paths << File.expand_path("fixtures", __dir__)
end

# 6. Global Minitest config
module ActiveSupport
  class TestCase
    parallelize(workers: :number_of_processors)

    # Auto-load all fixtures from engine + dummy app
    fixtures :all
  end
end
