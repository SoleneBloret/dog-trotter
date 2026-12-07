class WalksController < ApplicationController
  before_action :set_walk, only: %i[show reroute]

  def create
    @walk = current_user.dog.walks.new(walk_params)
    if @walk.save
      @walk.generate_route!
      redirect_to @walk
    else
      redirect_to root_path, alert: @walk.errors.full_messages.to_sentence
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

  private

  def set_walk
    @walk = current_user.walks.find(params[:id])
  end

  def walk_params
    params.require(:walk).permit(:start_lat, :start_lng, :target_duration, :target_distance, :activity)
  end
end
