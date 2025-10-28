# app/jobs/imdb_import_job.rb
require "zlib"
require "csv"

class ImdbImportJob < ApplicationJob
  queue_as :default

  def perform(titles_path, ratings_path, user_id)
    Rails.logger.info "=== Починаємо імпорт ==="

    titles_tsv = extract_gzip(titles_path)
    ratings_tsv = extract_gzip(ratings_path)

    Rails.logger.info "✅ Файли розпаковано!"

    # Побудуємо словник рейтингів у пам'яті (він маленький)
    ratings_hash = {}
    CSV.foreach(ratings_tsv, col_sep: "\t", headers: true) do |r|
      ratings_hash[r["tconst"]] = {
        average_rating: r["averageRating"],
        num_votes: r["numVotes"]
      }
    end
    Rails.logger.info "📊 Рейтинги завантажено: #{ratings_hash.size} записів"

    imported = 0
    batch = []

    CSV.foreach(titles_tsv, col_sep: "\t", headers: true) do |row|
      next if row["tconst"].blank?

      rating = ratings_hash[row["tconst"]] || {}

      batch << {
        tconst: row["tconst"],
        title_type: row["titleType"],
        primary_title: row["primaryTitle"],
        original_title: row["originalTitle"],
        is_adult: row["isAdult"].to_i == 1,
        start_year: row["startYear"].to_i,
        end_year: row["endYear"].to_i,
        runtime_minutes: row["runtimeMinutes"].to_i,
        genres: row["genres"],
        created_at: Time.current,
        updated_at: Time.current
      }

      # Кожні 1000 рядків — вставляємо в базу
      if batch.size >= 1000
        Title.insert_all(batch)
        imported += batch.size
        batch.clear
        Rails.logger.info "Імпортовано #{imported} записів..."
      end
    end

    # Якщо залишилось трохи записів — додаємо їх
    unless batch.empty?
      Title.insert_all(batch)
      imported += batch.size
    end

    Rails.logger.info "✅ Імпорт завершено! Загалом #{imported} titles."
  end

  private

  def extract_gzip(file_path)
    output_path = file_path.sub(".gz", "")
    Zlib::GzipReader.open(file_path) do |gz|
      File.open(output_path, "w") { |f| f.write(gz.read) }
    end
    output_path
  end
end
