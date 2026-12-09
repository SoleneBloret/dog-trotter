class WalksController < ApplicationController
  before_action :set_walk, only: %i[show reroute start track finish]

  # Écran « Mes balades » : les balades terminées, de la plus récente à la plus ancienne, groupées par mois.
  def index
    @walks_by_month = current_user.walks.finished.order(ended_at: :desc)
                                  .group_by { |walk| walk.ended_at.beginning_of_month }
  end

  # Écran « Critères de balade » : 45 min (ou 3 km) à pied par défaut, ou les critères de la balade affichée.
  def new
    @walk = current_user.dog.walks.new(target_duration: 45, target_distance: 3000, activity: :walk)
    return unless params[:walk]

    @walk.target_duration = nil if prefill_params[:target_distance].present?
    @walk.assign_attributes(prefill_params)
  end

  def create
    @walk = current_user.dog.walks.new(walk_params)
    if @walk.save
      @walk.generate_route!
      redirect_to @walk
    else
      render :new, status: :unprocessable_content
    end
  end

  def show
  end

  def reroute
    if @walk.generated?
      @walk.generate_route!
      redirect_to @walk
    else
      redirect_to @walk, alert: "Cette balade a déjà commencé."
    end
  end

  def start
    if @walk.start!
      redirect_to @walk, notice: "C'est parti ! Bonne balade."
    else
      redirect_to @walk, alert: "Cette balade ne peut pas démarrer."
    end
  end

  # Guidage : positions GPS reçues pendant la balade (JSON : { points: [[lng, lat], …], detoured: bool }).
  def track
    if @walk.record_track!(params[:points], detoured: params[:detoured])
      render json: { actual_distance: @walk.actual_distance }
    else
      head :unprocessable_content
    end
  end

  # La page de la balade terminée est le rapport.
  # Le formulaire envoie les dernières positions pas encore transmises (champ track, JSON).
  def finish
    record_last_positions
    if @walk.finish!
      redirect_to @walk
    else
      redirect_to @walk, alert: "Cette balade n'est pas en cours."
    end
  end

  private

  def record_last_positions
    return if params[:track].blank?

    data = JSON.parse(params[:track])
    @walk.record_track!(data["points"], detoured: data["detoured"]) if data.is_a?(Hash)
  rescue JSON::ParserError
    nil
  end

  def set_walk
    @walk = current_user.walks.find(params[:id])
  end

  # Le formulaire envoie la durée et la distance : seul le critère du mode choisi est gardé.
  def walk_params
    attributes = params.require(:walk).permit(:start_lat, :start_lng, :target_duration, :target_distance, :activity)
    case params[:mode]
    when "distance" then attributes.except(:target_duration)
    when "duration" then attributes.except(:target_distance)
    else attributes
    end
  end

  def prefill_params
    params.require(:walk).permit(:target_duration, :target_distance, :activity)
  end
end
