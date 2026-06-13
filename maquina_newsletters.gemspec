require_relative "lib/maquina_newsletters/version"

Gem::Specification.new do |spec|
  spec.name = "maquina_newsletters"
  spec.version = MaquinaNewsletters::VERSION
  spec.authors = ["Mario Alberto Chávez"]
  spec.email = ["mario.chavez@gmail.com"]
  spec.homepage = "https://maquina.app"
  spec.summary = "Rails engine for generating and managing Maquina newsletter emails."
  spec.description = "MaquinaNewsletters is a Rails engine that provides functionality for creating, scheduling, and managing newsletter emails. It includes email templates, recipient management, and integration with ActiveStorage for assets. Built with Rails 8 and following best practices for email automation."
  spec.license = "MIT"

  # Rails 8 requires Ruby 3.2+.
  spec.required_ruby_version = ">= 3.2.0"

  # Allow pushing to GitHub for development
  spec.metadata["allowed_push_host"] = "https://rubygems.org"

  spec.metadata["homepage_uri"] = spec.homepage
  spec.metadata["source_code_uri"] = "https://github.com/maquina-app/maquina_newsletters"
  spec.metadata["changelog_uri"] = "https://github.com/maquina-app/maquina_newsletters/releases"

  spec.files = Dir.chdir(File.expand_path(__dir__)) do
    Dir["{app,config,db,lib}/**/*", "MIT-LICENSE", "Rakefile", "README.md"]
  end

  spec.add_dependency "rails", ">= 8.0.0.a"

  spec.add_development_dependency "sqlite3", ">= 1.4.0"
  spec.add_development_dependency "standard"
end
