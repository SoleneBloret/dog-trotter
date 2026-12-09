class Walk < ApplicationRecord
  # Vitesses de référence (km/h), cf. specs V1.
  SPEEDS_KMH = { "walk" => 4.5, "run" => 8.0 }.freeze
  DURATIONS = [15, 20, 30, 45, 60, 90].freeze # minutes
  DISTANCES = [1000, 2000, 3000, 5000, 8000, 10_000].freeze # mètres (à valider)
  # Rapport : longueur moyenne d'un pas humain (m), selon l'allure.
  STEP_LENGTHS_M = { "walk" => 0.75, "run" => 1.1 }.freeze
  # Rapport : longueur d'une foulée du chien (m) selon son gabarit ; une foulée = 4 pattes posées.
  DOG_STRIDES_M = { "small" => 0.4, "medium" => 0.7, "large" => 1.0 }.freeze

  include Tracking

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

    # Tracé vide dès le départ : la distance réelle partira de 0, même si le GPS ne mesure rien.
    update!(started_at: Time.current, track: [], actual_distance: 0)
  end

  # « Terminer » : la balade en cours est terminée.
  def finish!
    return false unless in_progress?

    update!(ended_at: Time.current)
  end

  # --- Rapport (US 8), calculé depuis la balade, sans table dédiée ---
  # La distance parcourue est celle mesurée par GPS (0 si l'on n'a pas bougé).
  # Les balades d'avant le guidage n'ont pas de tracé : on garde la boucle prévue.

  def walked_distance
    tracked? ? actual_distance.to_i : (planned_distance || estimated_distance)
  end

  def tracked? = !track.nil?

  def elapsed_seconds
    return unless started_at && ended_at

    (ended_at - started_at).round
  end

  # Durée réelle en minutes (au moins 1 pour une balade terminée).
  def elapsed_minutes
    return unless elapsed_seconds

    [(elapsed_seconds / 60.0).round, 1].max
  end

  # Vitesse moyenne (km/h, 1 décimale) ; nil si la durée est nulle.
  def average_speed_kmh
    return unless walked_distance && elapsed_seconds&.positive?

    (walked_distance / 1000.0 / (elapsed_seconds / 3600.0)).round(1)
  end

  # Estimation : distance ÷ longueur d'un pas (marche ou course).
  def human_steps
    return unless walked_distance

    (walked_distance / STEP_LENGTHS_M.fetch(activity)).round
  end

  # Estimation : distance ÷ foulée du chien (selon son gabarit) × 4 pattes.
  def dog_paw_steps
    return unless walked_distance

    (walked_distance / DOG_STRIDES_M.fetch(dog.size) * 4).round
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
