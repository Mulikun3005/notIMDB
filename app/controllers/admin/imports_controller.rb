class Admin::ImportsController < ApplicationController
  before_action :authenticate_user!
  before_action :check_admin

  def new
  end

  def create
    puts ">>> ВХІД У CREATE!"
    titles = params[:titles_file]
    ratings = params[:ratings_file]

    unless titles.present? && ratings.present?
      puts "⚠️ pls add 2 files"  # наприклад
      flash[:alert] = "Будь ласка, завантаж обидва файли: titles і ratings."
      return redirect_to admin_import_path
    end

    unless valid_file?(titles) && valid_file?(ratings)
      puts "⚠️ wrong type"  # наприклад
      flash[:alert] = "Файли мають бути у форматі .tsv.gz"
      return redirect_to admin_import_path
    end

    unless gzip_file?(titles) && gzip_file?(ratings)
      puts "⚠️ not archive"  # наприклад
      flash[:alert] = "Обидва файли мають бути архівами GZIP (.gz)"
      return redirect_to admin_import_path
    end

    limit = 300.megabytes
    if titles.size > limit || ratings.size > limit
      flash[:alert] = "Файли завеликі! Ліміт 50 МБ."
      return redirect_to admin_import_path
    end

    tmp_dir = Rails.root.join("tmp", "imdb_uploads")
    FileUtils.mkdir_p(tmp_dir)

    titles_path  = tmp_dir.join("#{SecureRandom.hex(8)}_titles.tsv.gz")
    ratings_path = tmp_dir.join("#{SecureRandom.hex(8)}_ratings.tsv.gz")

    File.open(titles_path, "wb")  { |f| f.write(titles.read) }
    File.open(ratings_path, "wb") { |f| f.write(ratings.read) }

    puts "==> Імпорт запускається..."
    ImdbImportService.new(titles_path, ratings_path).call
    puts "==> Імпорт завершено."


    flash[:notice] = "Файли пройшли перевірку! Імпорт запущено у фоновому режимі."
    redirect_to admin_import_path

  rescue => e
    Rails.logger.error("Помилка імпорту: #{e.message}")
    flash[:alert] = "Помилка при запуску імпорту: #{e.message}"
    redirect_to admin_import_path
  end

  private

  def check_admin
    redirect_to root_path, alert: "Access denied!" unless current_user&.admin?
  end

  def valid_file?(file)
    File.extname(file.original_filename) == ".gz" &&
      file.original_filename.end_with?(".tsv.gz")
  end

  def gzip_file?(file)
    %w[application/gzip application/x-gzip application/octet-stream].include?(file.content_type)
  end
end
