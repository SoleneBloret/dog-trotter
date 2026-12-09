# Guidage pendant la balade : tracé GPS réel, km réel et étapes (virages) de la boucle.
class Walk
  module Tracking
    extend ActiveSupport::Concern

    # Garde-fou sur le tracé GPS envoyé par le navigateur (≈ 4 h à un point toutes les 3 s).
    MAX_TRACK_POINTS = 5000

    # Ajoute au tracé réel les positions GPS reçues ([[lng, lat], …]), sans celles déjà reçues
    # (le formulaire « Terminer » peut renvoyer les dernières), et recalcule la distance réellement parcourue.
    # detoured : le navigateur a vu l'utilisateur quitter la boucle.
    def record_track!(points, detoured: false)
      return false unless in_progress?

      recent = (track || []).last(200)
      self.track = ((track || []) + (clean_points(points) - recent)).last(MAX_TRACK_POINTS)
      self.actual_distance = GeoDistance.path_length(track).round
      self.detoured ||= ActiveModel::Type::Boolean.new.cast(detoured) || false
      save!
    end

    # Étapes de guidage d'openrouteservice (virages), vides pour une boucle générée sans instructions.
    def route_steps
      return [] unless route?

      route_geojson.dig("features", 0, "properties", "segments").to_a.flat_map { |segment| segment["steps"].to_a }
    end

    private

    # Garde les points [lng, lat] valides ; ignore le reste sans lever d'erreur.
    def clean_points(points)
      Array(points).first(MAX_TRACK_POINTS).filter_map do |point|
        lng, lat = Array(point).first(2).map { |value| Float(value, exception: false) }
        [lng.round(6), lat.round(6)] if lng && lat && lng.between?(-180, 180) && lat.between?(-90, 90)
      end
    end
  end
end
