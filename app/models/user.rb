class User < ApplicationRecord
  # Include default devise modules. Others available are:
  # :confirmable, :lockable, :timeoutable, :trackable and :omniauthable
  devise :database_authenticatable, :registerable,
         :recoverable, :rememberable, :validatable

  has_one :dog, dependent: :destroy
  has_many :walks, through: :dog

  validates :first_name, :last_name, presence: true
end
