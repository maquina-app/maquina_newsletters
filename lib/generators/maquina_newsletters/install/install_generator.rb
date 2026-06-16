# frozen_string_literal: true

require "rails/generators/base"

module MaquinaNewsletters
  module Generators
    # Installs the MaquinaNewsletters engine into a host Rails app:
    #
    #   bin/rails generate maquina_newsletters:install
    #
    # Mounts the engine, writes the configuration initializer, ensures the
    # ActiveStorage + ActionText (Trix) dependencies the newsletter body relies
    # on are set up, and copies the engine's migrations into the host.
    class InstallGenerator < Rails::Generators::Base
      source_root File.expand_path("templates", __dir__)

      desc "Install MaquinaNewsletters: mount, initializer, dependencies, migrations."

      class_option :mount_path, type: :string, default: "/backstage/newsletters",
        desc: "Where to mount the engine in the host's routes"

      def mount_engine
        route_line = %(mount MaquinaNewsletters::Engine => "#{options[:mount_path]}")
        routes_file = "config/routes.rb"

        if File.exist?(File.join(destination_root, routes_file)) &&
            File.read(File.join(destination_root, routes_file)).include?("MaquinaNewsletters::Engine")
          say_status :skip, "engine already mounted", :blue
          return
        end

        route route_line
      end

      def create_initializer
        template "initializer.rb", "config/initializers/maquina_newsletters.rb"
      end

      # The newsletter body is an ActionText rich-text field with image
      # attachments, so the host needs ActiveStorage + ActionText (Trix). Run
      # their installers if they don't appear to be set up yet.
      def install_active_storage
        if migration_exists?("create_active_storage_tables")
          say_status :skip, "ActiveStorage already installed", :blue
        else
          rails_command "active_storage:install", inline: true
        end
      end

      def install_action_text
        if File.exist?(File.join(destination_root, "app/assets/stylesheets/actiontext.css"))
          say_status :skip, "ActionText already installed", :blue
        else
          rails_command "action_text:install", inline: true
        end
      end

      def install_migrations
        rails_command "maquina_newsletters:install:migrations", inline: true
      end

      def show_post_install_message
        say ""
        say "=" * 64
        say "  MaquinaNewsletters installed.", :green
        say "=" * 64
        say ""
        say "Next steps:"
        say ""
        say "1. Review config/initializers/maquina_newsletters.rb — set"
        say "   recipient_model/scope/email_attr and base_controller_class."
        say ""
        say "2. Authentication is the HOST's job. Point base_controller_class at"
        say "   your authenticated base controller (e.g. \"BackstageController\"),"
        say "   or enable the engine's optional HTTP Basic Auth fallback."
        say ""
        say "3. Apply the migrations:"
        say "     bin/rails db:migrate"
        say ""
        say "4. Add the engine's styles to your Tailwind build. The engine ships"
        say "   its CSS via the tailwindcss-rails engines convention; opt in by"
        say "   importing it in app/assets/tailwind/application.css:"
        say ""
        say "     @import \"../builds/tailwind/maquina_newsletters\";"
        say ""
        say "   then regenerate the engine bridges and rebuild:"
        say "     bin/rails tailwindcss:build"
        say ""
        say "Mounted at: #{options[:mount_path]}"
        say ""
      end

      private

      def migration_exists?(name)
        Dir.glob(File.join(destination_root, "db/migrate/*_#{name}.*rb")).any?
      end
    end
  end
end
