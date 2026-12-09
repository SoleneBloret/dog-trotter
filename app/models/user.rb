class User < ApplicationRecord
  # Include default devise modules. Others available are:
  # :confirmable, :lockable, :timeoutable, :trackable and :omniauthable
  devise :database_authenticatable, :registerable,
         :recoverable, :rememberable, :validatable

  has_one :dog, dependent: :destroy
  has_many :walks, through: :dog

  validates :first_name, :last_name, presence: true

  # Les 3 chiffres du tableau de bord : balades terminées dans le mois, distance (m), temps (min).
  def monthly_stats(at = Time.current)
    month_walks = walks.finished.where(ended_at: at.all_month)
    {
      count: month_walks.size,
      distance: month_walks.sum(&:walked_distance), # km réel (GPS) quand il existe
      minutes: (month_walks.sum { |walk| walk.ended_at - walk.started_at } / 60).round
    }
  end
end
