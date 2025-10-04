class CreateTitles < ActiveRecord::Migration[8.0]
  def change
    create_table :titles do |t|
      t.string :tconst
      t.string :title_type
      t.string :primary_title
      t.string :original_title
      t.boolean :is_adult
      t.integer :start_year
      t.integer :end_year
      t.integer :runtime_minutes
      t.string :genres

      t.timestamps
    end

    add_index :titles, :tconst, unique: true
    add_index :titles, [ :title_type, :start_year ]
  end
end
