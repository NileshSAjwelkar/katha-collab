class CharactersController < ApplicationController
  before_action :authenticate_user!
  before_action :set_story
  before_action :set_character, only: [:show, :edit, :update, :destroy]
  before_action :check_participation, except: [:index]

  def index
    @characters = @story.characters.includes(:creator)
    @character = @story.characters.build if can_create_character?
  end

  def new
    @character = @story.characters.build
    redirect_to story_characters_path(@story) unless can_create_character?
  end

  def create
    @character = @story.characters.build(character_params)
    @character.creator = current_user

    if @character.save
      redirect_to story_characters_path(@story), notice: 'Character created successfully!'
    else
      @characters = @story.characters.includes(:creator)
      render :index, status: :unprocessable_entity
    end
  end

  def edit
    redirect_to story_characters_path(@story) unless @character.can_be_edited_by?(current_user)
  end

  def update
    redirect_to story_characters_path(@story) unless @character.can_be_edited_by?(current_user)
    
    if @character.update(character_params)
      redirect_to story_characters_path(@story), notice: 'Character updated successfully!'
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    if @character.can_be_edited_by?(current_user)
      @character.destroy
      redirect_to story_characters_path(@story), notice: 'Character deleted successfully!'
    else
      redirect_to story_characters_path(@story), alert: 'You cannot delete this character.'
    end
  end

  private

  def set_story
    @story = Story.find(params[:story_id])
  end

  def set_character
    @character = @story.characters.find(params[:id])
  end

  def check_participation
    unless @story.user_participating?(current_user)
      redirect_to @story, alert: 'You must be participating in this story to manage characters.'
    end
  end

  def can_create_character?
    @story.user_participating?(current_user) && @story.open_for_participants?
  end

  def character_params
    params.require(:character).permit(:name, :description, traits: [])
  end
end
