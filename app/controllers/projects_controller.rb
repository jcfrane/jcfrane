class ProjectsController < ApplicationController
  before_action :cache_at_edge

  def index
    @page = Page.at("projects")
    @projects = Project.in_order.with_attached_picture.group_by(&:section)
  end
end
