class StoriesController < ApplicationController
  before_action :authenticate_user!
  before_action :set_story, only: [:show, :edit, :update, :destroy, :join, :start_session, :end_session, :chat]
  before_action :ensure_owner, only: [:edit, :update, :destroy, :start_session]

  def index
    case params[:filter]
    when 'my_stories'
      @stories = current_user.created_stories.recent
    when 'joinable'
      @stories = Story.available_to_join.recent
    when 'in_progress'
      @stories = Story.joins(:participations).where(participations: { user: current_user }, status: 'in_progress').recent
    else # all stories
      @stories = Story.includes(:creator, :participations, :story_session).recent
    end
  end

  def show
    @participation = current_user.participations.find_by(story: @story)
    @characters = @story.characters.includes(:creator)
    @contributions = @story.story_contributions.includes(:user).ordered
    @story_session = @story.story_session
  end

  def new
    @story = current_user.created_stories.build
  end

  def create
    @story = current_user.created_stories.build(story_params)
    
    # Set status based on the submit button clicked
    @story.status = params[:commit] == 'open' ? 'open_for_participants' : 'draft'
    
    if @story.save
      # Automatically create a participation record for the creator
      @story.participations.create!(
        user: current_user,
        role: :moderator,
        joined_at: Time.current
      )
      
      message = @story.open_for_participants? ? 
        'Story created and opened for participants! Share it so others can join.' :
        'Story created as draft. You can edit it and open for participants when ready.'
      
      redirect_to @story, notice: message
    else
      render :new, status: :unprocessable_entity
    end
  end

  def edit
  end

  def update
    if @story.update(story_params)
      redirect_to @story, notice: 'Story updated successfully!'
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    @story.destroy
    redirect_to stories_path, notice: 'Story deleted successfully.'
  end

  def join
    if @story.can_join?(current_user)
      @story.participations.create!(
        user: current_user,
        role: :participant,
        joined_at: Time.current
      )
      redirect_to @story, notice: 'Successfully joined the story!'
    else
      redirect_to @story, alert: 'Unable to join this story.'
    end
  end

  def start_session
    if @story.ready_to_start?
      @story.update!(status: :in_progress)
      
      session = @story.create_story_session!(
        status: :active,
        started_at: Time.current,
        expires_at: @story.session_duration_minutes.minutes.from_now,
        current_turn: @story.participants.order('participations.joined_at').first
      )
      
      redirect_to chat_story_path(@story), notice: 'Story session started!'
    else
      redirect_to @story, alert: 'Need at least 2 participants to start the session.'
    end
  end

  def end_session
    @story_session = @story.story_session
    
    unless @story_session&.active?
      redirect_to @story, alert: 'No active session to end.'
      return
    end

    # Check if user can moderate this story
    unless current_user.can_moderate?(@story)
      redirect_to @story, alert: 'Only moderators can end the session.'
      return
    end

    if @story_session.end_session!(ended_by: current_user)
      # Create notifications for all other participants
      create_session_ended_notifications
      redirect_to @story, notice: 'Story session ended successfully!'
    else
      redirect_to @story, alert: 'Failed to end the session.'
    end
  end

  def chat
    @story_session = @story.story_session
    @contributions = @story.story_contributions.includes(:user).ordered
    @new_contribution = StoryContribution.new(story: @story)
    @participants = @story.participants.includes(:participations)
    
    # Check if session has expired
    if @story_session&.expired?
      @story_session.update!(status: :expired)
      @story.update!(status: :completed)
    end
  end

  private

  def set_story
    @story = Story.find(params[:id])
  end

  def ensure_owner
    unless @story.creator == current_user
      redirect_to @story, alert: 'Only the story creator can perform this action.'
    end
  end

  def story_params
    params.require(:story).permit(:title, :theme, :description, :max_participants, :session_duration_minutes, :turn_time_limit_minutes, :opening_line)
  end

  def create_session_ended_notifications
    # Get all participants except the one who ended the session
    other_participants = @story.participants.where.not(id: current_user.id)
    
    other_participants.each do |participant|
      participant.notifications.create!(
        message: "#{current_user.name} ended the story session for \"#{@story.title}\". The story is now complete!",
        notifiable: @story_session,
        notification_type: 'session_ended'
      )
    end
  end
end
