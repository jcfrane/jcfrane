class Admin::ProjectsController < Admin::BaseController
  before_action :set_project, only: %i[ edit update destroy move ]

  def index
    @projects = Project.in_order.sort_by { |project| Project::SECTIONS.index(project.section) }
  end

  def new
    @project = Project.new
  end

  def create
    @project = Project.new(project_params)
    save_project(:new)
  end

  def edit
  end

  def update
    @project.assign_attributes(project_params)
    save_project(:edit)
  end

  def destroy
    @project.destroy!
    redirect_to admin_projects_path, notice: "Project deleted."
  end

  def move
    @project.move(params[:direction] == "up" ? -1 : 1)
    redirect_to admin_projects_path
  end

  private

  def set_project
    @project = Project.find(params[:id])
  end

  def save_project(template)
    if @project.save
      redirect_to admin_projects_path, notice: "#{@project.name} saved. Visitors see the change within five minutes."
    else
      render template, status: :unprocessable_entity
    end
  end

  def project_params
    params.expect(project: %i[ name section summary url language stars on_home_page picture ])
  end
end
