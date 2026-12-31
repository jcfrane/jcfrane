class PagesController < ApplicationController
  before_action :cache_at_edge

  def home
  end
end
