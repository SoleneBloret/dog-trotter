class CreateWalks < ActiveRecord::Migration[8.1]
  def change
    create_table :walks do |t|
      t.references :dog, null: false, foreign_key: true
      t.decimal :start_lat, precision: 10, scale: 6, null: false
      t.decimal :start_lng, precision: 10, scale: 6, null: false
      t.integer :target_duration # minutes
      t.integer :target_distance # mètres
      t.integer :activity, null: false
      t.integer :seed
      t.integer :planned_distance # mètres, renvoyée par ORS
      t.jsonb :route_geojson # tracé renvoyé par ORS
      t.datetime :started_at
      t.datetime :ended_at

      t.timestamps
    end
  end
end
