class StoryContributionsController < ApplicationController
  before_action :authenticate_user!
  before_action :set_story
  before_action :ensure_participant
  before_action :ensure_current_turn, only: [:create]

  def create
    @contribution = @story.story_contributions.build(contribution_params)
    @contribution.user = current_user

    if @contribution.save
      # Create notifications for other participants
      create_contribution_notifications(@contribution)
      
      # Advance to next participant's turn
      @story.story_session&.advance_turn!
      
      # Send turn notification to the next participant
      send_turn_notification
      
      redirect_to chat_story_path(@story), notice: 'Your contribution has been added!'
    else
      @story_session = @story.story_session
      @contributions = @story.story_contributions.includes(:user).ordered
      @new_contribution = @contribution
      @participants = @story.participants.includes(:participations)
      
      render 'stories/chat', status: :unprocessable_entity
    end
  end

  def destroy
    @contribution = @story.story_contributions.find(params[:id])
    
    if @contribution.user == current_user || @story.creator == current_user
      @contribution.destroy
      redirect_to chat_story_path(@story), notice: 'Contribution removed.'
    else
      redirect_to chat_story_path(@story), alert: 'You can only delete your own contributions.'
    end
  end

  private

  def set_story
    @story = Story.find(params[:story_id])
  end

  def ensure_participant
    unless current_user.is_participating_in?(@story)
      redirect_to @story, alert: 'You must be a participant to contribute to this story.'
    end
  end

  def ensure_current_turn
    unless current_user.can_contribute_to?(@story)
      redirect_to chat_story_path(@story), alert: 'It is not your turn to contribute.'
    end
  end

  def contribution_params
    params.require(:story_contribution).permit(:content)
  end

  def create_contribution_notifications(contribution)
    # Get all participants except the contributor
    other_participants = @story.participants.where.not(id: current_user.id)
    
    other_participants.each do |participant|
      participant.notifications.create!(
        message: "#{current_user.name} added a new contribution to \"#{@story.title}\".",
        notifiable: contribution,
        notification_type: 'story_contribution'
      )
    end
  end

  def send_turn_notification
    return unless @story.story_session&.active?
    
    next_participant = @story.story_session.current_turn
    return unless next_participant
    
    # Create both a persistent notification and a toast
    next_participant.notifications.create!(
      message: "It's your turn to add to \"#{@story.title}\"! You have #{@story.turn_time_limit_minutes} minutes to contribute.",
      notifiable: @story,
      notification_type: 'turn_notification'
    )
    
    # Send real-time toast notification
    toast_html = ApplicationController.render(
      partial: 'shared/toast',
      locals: {
        toast_id: SecureRandom.hex(8),
        message: "It's your turn! You have #{@story.turn_time_limit_minutes} minutes to add to \"#{@story.title}\".",
        title: "Your Turn! 🎯",
        type: 'turn',
        duration: 8000 # 8 seconds for turn notifications
      }
    )
    
    Turbo::StreamsChannel.broadcast_append_to(
      "user_#{next_participant.id}_notifications",
      target: "toast_container",
      html: toast_html
    )
  end
end
