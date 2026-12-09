# Guidage : tracé GPS réel de la balade et distance réellement parcourue.
class AddTrackToWalks < ActiveRecord::Migration[8.1]
  def change
    add_column :walks, :actual_distance, :integer # mètres, calculés depuis track
    add_column :walks, :track, :jsonb             # [[lng, lat], …] dans l'ordre de passage
    add_column :walks, :detoured, :boolean, null: false, default: false # sorti de la boucle en route
  end
end
