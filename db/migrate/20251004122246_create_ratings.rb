class CreateRatings < ActiveRecord::Migration[8.0]
  def change
    create_table :ratings do |t|
      t.string :tconst
      t.float :average_rating
      t.integer :num_votes

      t.timestamps
    end
  end
end
