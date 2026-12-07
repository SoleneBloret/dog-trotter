class Dog < ApplicationRecord
  belongs_to :user
  has_many :walks, dependent: :destroy

  # validate: true => une valeur inconnue donne une erreur de validation au lieu d'une ArgumentError.
  enum :sex, { male: 0, female: 1 }, validate: true
  enum :size, { small: 0, medium: 1, large: 2 }, validate: true

  validates :name, presence: true
  validates :user_id, uniqueness: true
end
