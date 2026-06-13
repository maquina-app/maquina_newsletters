# frozen_string_literal: true

# Public landing page for the dummy app. Unauthenticated (inherits the plain
# ApplicationController, not BackstageController), with a link into the
# backstage newsletters engine.
class HomeController < ApplicationController
  def index
  end
end
