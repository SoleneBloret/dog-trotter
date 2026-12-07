class DogsController < ApplicationController
  skip_before_action :require_dog, only: %i[new create]
  before_action :redirect_if_dog_exists, only: %i[new create]

  def new
    @dog = Dog.new
  end

  def create
    @dog = current_user.build_dog(dog_params)
    if @dog.save
      redirect_to root_path, notice: "Le profil de #{@dog.name} est créé."
    else
      render :new, status: :unprocessable_content
    end
  end

  def edit
    @dog = current_user.dog
  end

  def update
    @dog = current_user.dog
    if @dog.update(dog_params)
      redirect_to root_path, notice: "Le profil de #{@dog.name} est mis à jour."
    else
      render :edit, status: :unprocessable_content
    end
  end

  private

  def dog_params
    params.require(:dog).permit(:name, :breed, :sex, :size)
  end

  # Un seul chien en V1 : si le chien existe déjà, on propose de le modifier.
  def redirect_if_dog_exists
    redirect_to edit_dog_path if current_user.dog
  end
end
