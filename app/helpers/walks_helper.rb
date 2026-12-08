module WalksHelper
  ACTIVITY_LABELS = { "walk" => "Marche", "run" => "Course" }.freeze

  # 45 → « 45 min », 60 → « 1 h », 90 → « 1 h 30 »
  def duration_label(minutes)
    hours, rest = minutes.divmod(60)
    return "#{rest} min" if hours.zero?

    rest.zero? ? "#{hours} h" : "#{hours} h #{rest.to_s.rjust(2, '0')}"
  end

  # 3000 → « 3 km », 3375 → « 3,4 km »
  def distance_label(meters)
    km = number_with_precision(meters / 1000.0, precision: 1, strip_insignificant_zeros: true, separator: ",")
    "#{km} km"
  end

  def activity_label(activity)
    ACTIVITY_LABELS.fetch(activity.to_s)
  end

  def distance_mode?(walk)
    walk.target_distance.present? && walk.target_duration.blank?
  end

  # Critères d'une balade, pour préremplir le formulaire (« Modifier les critères »).
  def criteria_params(walk)
    walk.slice(:target_duration, :target_distance, :activity).compact
  end

  # Vitesses envoyées au contrôleur Stimulus pour l'encadré d'estimation.
  def walk_speeds_json
    Walk::SPEEDS_KMH.to_json
  end
end
