class ApplicationController < ActionController::Base
  before_action :authenticate_user!
  before_action :configure_permitted_parameters, if: :devise_controller?
  before_action :require_dog, unless: :devise_controller?

  private

  def configure_permitted_parameters
    devise_parameter_sanitizer.permit(:sign_up, keys: %i[first_name last_name])
    devise_parameter_sanitizer.permit(:account_update, keys: %i[first_name last_name])
  end

  # Premier passage : un utilisateur connecté sans chien est envoyé vers la création du profil du chien.
  def require_dog
    return unless user_signed_in? && current_user.dog.nil?

    redirect_to new_dog_path
  end
end
