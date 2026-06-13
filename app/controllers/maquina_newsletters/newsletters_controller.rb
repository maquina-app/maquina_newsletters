# frozen_string_literal: true

module MaquinaNewsletters
  class NewslettersController < ApplicationController
    # Minimal controller stub for T18 routing tests AND T19 auth tests.
    # T19's auth test requires at least one action to exist so the
    # before_action chain runs. Full CRUD + actions are implemented in
    # T20–T23.

    def index
      head :ok
    end
  end
end
