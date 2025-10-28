class AddRatingsToTitles < ActiveRecord::Migration[8.0]
  def change
    add_column :titles, :average_rating, :float
    add_column :titles, :num_votes, :integer
  end
end
