require "csv"
require "zlib"

class ImdbImportService
  BATCH_SIZE = 1000

  def initialize(titles_path, ratings_path)
    @titles_path = titles_path
    @ratings_path = ratings_path
  end

  def call
    Rails.logger.info "=== Починаємо імпорт ==="

    titles_tsv = unpack_gzip(@titles_path)
    ratings_tsv = unpack_gzip(@ratings_path)
    Rails.logger.info "✅ Файли розпаковано!"

    ratings_hash = load_ratings(ratings_tsv)
    Rails.logger.info "📊 Рейтинги завантажено: #{ratings_hash.size}"

    import_titles(titles_tsv, ratings_hash)

    Rails.logger.info "✅ Імпорт завершено!"
  rescue => e
    Rails.logger.error "❌ Помилка імпорту: #{e.message}"
    raise e
  end

  private

  def unpack_gzip(path)
    tmp_path = path.sub(/\.gz$/, "")
    Zlib::GzipReader.open(path) do |gz|
      File.open(tmp_path, "w") { |f| f.write(gz.read) }
    end
    tmp_path
  end

  def load_ratings(path)
    ratings = {}

    begin
      CSV.foreach(path, col_sep: "\t", headers: true, liberal_parsing: true) do |row|
        ratings[row["tconst"]] = {
          average_rating: row["averageRating"].to_f,
          num_votes: row["numVotes"].to_i
        }
      end
    rescue CSV::MalformedCSVError => e
      Rails.logger.warn "⚠️ Пропущено пошкоджений рядок у ratings: #{e.message}"
      retry
    end

    ratings
  end

  def import_titles(path, ratings_hash)
    buffer = []
    total = 0

    CSV.foreach(path, col_sep: "\t", headers: true, liberal_parsing: true) do |row|
      begin
        next if row["tconst"].blank?

        buffer << {
          tconst: row["tconst"],
          title_type: row["titleType"],
          primary_title: row["primaryTitle"],
          original_title: row["originalTitle"],
          is_adult: row["isAdult"].to_i == 1,
          start_year: parse_int(row["startYear"]),
          end_year: parse_int(row["endYear"]),
          runtime_minutes: parse_int(row["runtimeMinutes"]),
          genres: row["genres"],
          average_rating: ratings_hash[row["tconst"]]&.dig(:average_rating),
          num_votes: ratings_hash[row["tconst"]]&.dig(:num_votes),
          created_at: Time.current,
          updated_at: Time.current
        }

        # вставка пакетом
        if buffer.size >= BATCH_SIZE
          Title.insert_all(buffer)
          total += buffer.size
          Rails.logger.info "✅ Імпортовано #{total} titles..."
          buffer.clear
        end

      rescue CSV::MalformedCSVError => e
        Rails.logger.warn "⚠️ Пропущено битий рядок у titles: #{e.message}"
        next
      rescue => e
        Rails.logger.error "⚠️ Помилка у рядку #{total + buffer.size + 1}: #{e.message}"
        next
      end
    end

    # вставляємо залишки буфера
    if buffer.any?
      Title.insert_all(buffer)
      total += buffer.size
    end

    Rails.logger.info "🎉 Імпорт завершено. Всього збережено #{total} titles."
  end

  def parse_int(value)
    Integer(value) rescue nil
  end
end
