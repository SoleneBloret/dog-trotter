module DogsHelper
  DOG_SEX_LABELS = { "male" => "Mâle", "female" => "Femelle" }.freeze
  DOG_SIZE_LABELS = { "small" => "Petit", "medium" => "Moyen", "large" => "Grand" }.freeze

  def dog_sex_options
    Dog.sexes.keys.map { |key| [DOG_SEX_LABELS.fetch(key), key] }
  end

  def dog_size_options
    Dog.sizes.keys.map { |key| [DOG_SIZE_LABELS.fetch(key), key] }
  end
end
