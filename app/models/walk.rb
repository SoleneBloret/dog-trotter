class Walk < ApplicationRecord
  # Vitesses de référence (km/h), cf. specs V1.
  SPEEDS_KMH = { "walk" => 4.5, "run" => 8.0 }.freeze
  DURATIONS = [15, 20, 30, 45, 60, 90].freeze # minutes
  DISTANCES = [1000, 2000, 3000, 5000, 8000, 10_000].freeze # mètres (à valider)

  belongs_to :dog

  enum :activity, { walk: 0, run: 1 }, validate: true

  validate :start_position_present
  validates :target_duration, :target_distance,
            numericality: { only_integer: true, greater_than: 0 }, allow_nil: true
  validate :target_duration_or_distance_present

  scope :finished, -> { where.not(ended_at: nil) }

  # Pas de colonne status : l'état se déduit des dates.
  def status
    if ended_at then :finished
    elsif started_at then :in_progress
    else :generated
    end
  end

  def generated? = status == :generated
  def in_progress? = status == :in_progress
  def finished? = status == :finished

  # Durée estimée (minutes) : la cible si elle est donnée, sinon déduite de la distance.
  def estimated_duration
    return target_duration if target_duration
    return unless target_distance && speed_kmh

    (target_distance / 1000.0 / speed_kmh * 60).round
  end

  # Distance estimée (mètres) : la cible si elle est donnée, sinon déduite de la durée.
  def estimated_distance
    return target_distance if target_distance
    return unless target_duration && speed_kmh

    (target_duration / 60.0 * speed_kmh * 1000).round
  end

  # Demande une boucle à openrouteservice et la garde sur la balade.
  # Un nouveau seed donne une autre boucle avec les mêmes critères (« Autre parcours »).
  # Renvoie false si aucun parcours n'a pu être calculé : la balade reste sans tracé.
  def generate_route!(seed: RoundTripGenerator.random_seed, generator: RoundTripGenerator.new)
    result = generator.call(lat: start_lat, lng: start_lng, length: estimated_distance, seed: seed)
    update!(seed: seed, route_geojson: result.geojson, planned_distance: result.distance)
  rescue RoundTripGenerator::Error => e
    Rails.logger.warn("[Walk##{id}] #{e.class} : #{e.message}")
    update!(seed: seed, route_geojson: nil, planned_distance: nil)
    false
  end

  def route? = route_geojson.present?

  # Durée estimée (minutes) de la boucle réellement tracée, avec la vitesse de référence.
  def planned_duration
    return estimated_duration unless planned_distance && speed_kmh

    (planned_distance / 1000.0 / speed_kmh * 60).round
  end

  # « Démarrer » : la balade passe en cours.
  def start!
    return false unless generated? && route?

    update!(started_at: Time.current)
  end

  private

  def start_position_present
    return if start_lat.present? && start_lng.present?

    errors.add(:base, "Votre position de départ est introuvable")
  end

  def speed_kmh
    SPEEDS_KMH[activity]
  end

  def target_duration_or_distance_present
    return if target_duration.present? || target_distance.present?

    errors.add(:base, "Indiquez une durée ou une distance")
  end
end
