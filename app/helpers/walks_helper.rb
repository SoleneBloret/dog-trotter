module WalksHelper
  ACTIVITY_LABELS = { "walk" => "Marche", "run" => "Course" }.freeze
  WEEKDAYS = %w[dimanche lundi mardi mercredi jeudi vendredi samedi].freeze # index = Date#wday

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

  # Écart distance réelle − prévue : « +0,4 km », « -0,2 km » ; nil sous 50 m (« 0 km » n'apprend rien).
  def distance_gap_label(walk)
    gap = walk.walked_distance - (walk.planned_distance || walk.estimated_distance)
    return if gap.abs < 50

    "#{gap.negative? ? '-' : '+'}#{distance_label(gap.abs)}"
  end

  # 4.3 → « 4,3 km/h »
  def speed_label(kmh)
    "#{number_with_precision(kmh, precision: 1, strip_insignificant_zeros: true, separator: ',')} km/h"
  end

  # 12345 → « 12 345 » (espace fine insécable, typographie française)
  def count_label(number)
    number_with_delimiter(number, delimiter: "\u202F")
  end

  # « 8 décembre 2026 »
  def walk_date_label(time)
    "#{time.day} #{PagesHelper::MONTHS[time.month - 1]} #{time.year}"
  end

  # « Mardi 8 décembre » (historique : l'année est dans le titre du mois)
  def walk_day_label(time)
    "#{WEEKDAYS[time.wday].capitalize} #{time.day} #{PagesHelper::MONTHS[time.month - 1]}"
  end

  # Sous-titre d'un mois de l'historique : « 2 balades · 6,2 km »
  def month_summary_label(walks)
    "#{pluralize(walks.size, 'balade')} · #{distance_label(walks.sum(&:walked_distance))}"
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
