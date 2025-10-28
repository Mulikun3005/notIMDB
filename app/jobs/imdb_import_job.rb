class ImdbImportJob < ApplicationJob
  queue_as :default

  def perform(titles_path, ratings_path, user_id)
    result = ImdbImportService.new(titles_path, ratings_path).call
    Rails.logger.info "🎯 Імпорт завершено: нових #{result[:created]}, оновлених #{result[:updated]}, пропущених #{result[:skipped]}"
  rescue => e
    Rails.logger.error "❌ Помилка імпорту в Job: #{e.message}"
    raise e
  end
end
