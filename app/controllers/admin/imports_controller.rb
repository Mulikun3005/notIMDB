class Admin::ImportController < ApplicationController
  before_action :authenticate_user!
  before_action :check_admin

  def new
  end

  def create
    titles = params[:titles_file]
    ratings = params[:ratings_file]

    if titles.present? && ratings.present?
      flash[:notice] = "Файли отримано: #{titles.original_filename} і #{ratings.original_filename}"
    else
      flash[:alert] = "Завантаж обидва файли!"
    end

    redirect_to admin_import_path
  end

  private

  def check_admin
    redirect_to root_path, alert: "Access denied!" unless current_user&.admin?
  end
end
