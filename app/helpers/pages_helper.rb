module PagesHelper
  MONTHS = %w[janvier février mars avril mai juin juillet août septembre octobre novembre décembre].freeze

  # « Décembre 2026 », sans dépendre d'une locale fr pour I18n.
  def month_label(date = Time.zone.today)
    "#{MONTHS[date.month - 1].capitalize} #{date.year}"
  end
end
