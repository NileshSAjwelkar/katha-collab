class StoriesController < ApplicationController
  before_action :authenticate_user!
  before_action :set_story, only: [ :show, :edit, :update, :destroy, :join, :leave, :start_session, :pause_session, :resume_session, :end_session, :chat ]
  before_action :ensure_owner, only: [ :edit, :update, :destroy, :start_session, :pause_session, :resume_session ]

  def index
    case params[:filter]
    when "my_stories"
      @stories = current_user.created_stories.recent
    when "joinable"
      @stories = Story.available_to_join.recent
    when "in_progress"
      @stories = Story.joins(:participations).where(participations: { user: current_user }, status: "in_progress").recent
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
    @story.status = params[:commit] == "open" ? "open_for_participants" : "draft"

    if @story.save
      # Automatically create a participation record for the creator
      @story.participations.create!(
        user: current_user,
        role: :moderator,
        joined_at: Time.current
      )

      message = @story.open_for_participants? ?
        "Story created and opened for participants! Share it so others can join." :
        "Story created as draft. You can edit it and open for participants when ready."

      redirect_to @story, notice: message
    else
      render :new, status: :unprocessable_entity
    end
  end

  def edit
  end

  def update
    if @story.update(story_params)
      redirect_to @story, notice: "Story updated successfully!"
    else
      render :edit, status: :unprocessable_entity
    end
  end

  def destroy
    @story.destroy
    redirect_to stories_path, notice: "Story deleted successfully."
  end

  def join
    if @story.can_join?(current_user)
      participation = @story.participations.create!(
        user: current_user,
        role: :participant,
        joined_at: Time.current
      )
      
  # Owner notification handled by Participation model callback
      
      respond_to do |format|
        format.html do
          # Set a flash key for toast and redirect
          flash[:toast] = { message: "You successfully joined \"#{@story.title}\"! Welcome to the story.", title: "Welcome! 🎉", type: "success", duration: 5000 }
          redirect_to @story
        end

        format.turbo_stream do
          # Send a toast notification directly using Manual JS Toast system
          toast_js = "window.showSuccessToast('You successfully joined \"#{@story.title}\"! Welcome to the story.', 'Welcome! 🎉', 5000);"
          render turbo_stream: [
            turbo_stream.action(:invoke, "call", toast_js)
          ]
        end
      end
    else
      respond_to do |format|
        format.html { redirect_to @story, alert: "Unable to join this story." }
        format.turbo_stream do
          render turbo_stream: turbo_stream.append("toast_container",
            '<div data-toast-trigger data-toast-message="Unable to join this story." data-toast-title="Error" data-toast-type="error" data-toast-duration="5000" style="display:none"></div>'
          )
        end
      end
    end
  end

  def leave
    if @story.can_leave?(current_user)
      participation = current_user.participations.find_by(story: @story)
      if participation
        # Store user info before destroying participation (for notification)
        leaving_user = participation.user

        participation.destroy!

        # Notify story creator about participant leaving
        notify_story_creator_of_leave(leaving_user)

        redirect_to stories_path, notice: "You have left the story successfully."
      else
        redirect_to @story, alert: "You are not participating in this story."
      end
    else
      redirect_to @story, alert: "Unable to leave this story at this time."
    end
  end

  def start_session
    if @story.ready_to_start?
      begin
        @story.update!(status: :in_progress)
        session = @story.start_new_session!

        # Send notifications to all participants about session start
        notify_all_participants_session_started(session)

        # The creator gets their toast via flash on redirect (no broadcast needed)
        flash_success("Story session started successfully! All participants have been notified.", "Session Started! 🚀")
        redirect_to chat_story_path(@story)

      rescue ActiveRecord::RecordInvalid => e
        Rails.logger.error "Failed to start story session: #{e.message}"
        
        # Handle specific error cases
        if e.message.include?("already active")
          flash_warning("Story session is already running!", "Session Active")
          redirect_to chat_story_path(@story)
        elsif e.message.include?("already been completed")
          flash_info("This story has already been completed.", "Story Complete")
          redirect_to @story
        else
          flash_error("Failed to start session: #{e.message}", "Session Error")
          redirect_to @story
        end
      end
    else
      flash_error("All #{@story.max_participants} participants must join before starting the session.", "Cannot Start Session")
      redirect_to @story
    end
  end

  def pause_session
    @story_session = @story.story_session

    unless @story_session&.active?
      flash_error("No active session to pause.", "Cannot Pause")
      redirect_to chat_story_path(@story)
      return
    end

    if @story_session.pause_session!
      # Broadcast pause UI update and toast to all participants
      broadcast_pause_state_to_all_participants(paused: true)

      flash_success("Session paused. All contributions are disabled until you resume.", "Session Paused ⏸️")
    else
      flash_error("Failed to pause the session.", "Error")
    end

    redirect_to chat_story_path(@story)
  end

  def resume_session
    @story_session = @story.story_session

    unless @story_session&.paused?
      flash_error("No paused session to resume.", "Cannot Resume")
      redirect_to chat_story_path(@story)
      return
    end

    if @story_session.resume_session!
      # Broadcast resume UI update and toast to all participants
      broadcast_pause_state_to_all_participants(paused: false)

      flash_success("Session resumed! Contributions are enabled again.", "Session Resumed ▶️")
    else
      flash_error("Failed to resume the session.", "Error")
    end

    redirect_to chat_story_path(@story)
  end

  def end_session
    @story_session = @story.story_session

    unless @story_session&.active? || @story_session&.paused?
      redirect_to @story, alert: "No active or paused session to end."
      return
    end

    # Check if user can moderate this story
    unless current_user.can_moderate?(@story)
      redirect_to @story, alert: "Only moderators can end the session."
      return
    end

    # Handle GET request - show confirmation page
    if request.get?
      # Render confirmation page (will look for end_session.html.erb)
      return
    end

    # Handle POST request - perform the actual action
    if @story_session.end_session!(ended_by: current_user)
      # Create notifications for all other participants
      create_session_ended_notifications
      redirect_to @story, notice: "Story session ended successfully!"
    else
      redirect_to @story, alert: "Failed to end the session."
    end
  end

  def chat
    @story_session = @story.story_session
    @contributions = @story.story_contributions.includes(:user).ordered
    @new_contribution = StoryContribution.new(story: @story)
    @participants = @story.participants.includes(:participations)

    # If there's no session, show a helpful message
    unless @story_session
      flash_info("This story doesn't have an active session yet. The story creator can start a session when ready.", "No Active Session")
    end

    # Check if session has expired
    if @story_session&.expired?
      @story_session.update!(status: :expired)
      @story.update!(status: :completed)
      flash_warning("The story session has expired and the story is now complete.", "Session Expired")
    end

    # Subscribe the user to the story contributions channel
    gon.push(story_id: @story.id) if defined?(gon)
  end

  private

  def set_story
    @story = Story.find(params[:id])
  rescue ActiveRecord::RecordNotFound
    redirect_to stories_path, alert: "The story you're looking for could not be found. It may have been deleted."
  end

  def ensure_owner
    unless @story.creator == current_user
      redirect_to @story, alert: "Only the story creator can perform this action."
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
        notification_type: "session_ended"
      )
    end
  end

  def send_initial_turn_notification(first_participant)
    return unless first_participant

    # Create persistent notification
    first_participant.notifications.create!(
      message: "The story session has started! It's your turn to begin \"#{@story.title}\". You have #{@story.turn_time_limit_minutes} minutes.",
      notifiable: @story,
      notification_type: "turn_notification"
    )

    # Log notification instead of broadcasting for now
    # This prevents the missing template error while maintaining the interface
    Rails.logger.info "=== INITIAL TURN NOTIFICATION: Story #{@story.id} started for #{first_participant.id} ==="
    # TODO: Implement proper Turbo Stream broadcasting for Manual JS Toast system
  end

  def notify_all_participants_session_started(session)
    # Get all participants (excluding the creator who started the session)
    other_participants = @story.participants.where.not(id: current_user.id)

    other_participants.each do |participant|
      # Create persistent notification
      participant.notifications.create!(
        message: "#{current_user.name} started the story session for \"#{@story.title}\"! The session is now live.",
        notifiable: @story,
        notification_type: "session_started"
      )

      # Send real-time toast notification with redirect
      broadcast_session_start_notification(participant, session)
    end

    # Also notify the first turn participant with special message
    first_participant = session.current_turn
    if first_participant && first_participant != current_user
      # Send enhanced toast for the person whose turn it is
      broadcast_first_turn_notification(first_participant, session)
    elsif first_participant && first_participant == current_user
      # If creator is first, still send the special first turn notification
      send_initial_turn_notification(first_participant)
    end
  end

  def broadcast_session_start_notification(participant, session)
    # Send toast notification via Turbo Stream
    broadcast_toast_to_user(
      participant,
      "#{current_user.name} started the story session for \"#{@story.title}\"! Click to join the live session.",
      type: "turn",
      title: "Session Started! 🚀",
      duration: 12000
    )
  end

  def broadcast_first_turn_notification(first_participant, session)
    # Send standard toast notification for first turn
    broadcast_toast_to_user(
      first_participant,
      "The story session has started and it's YOUR TURN! You have #{@story.turn_time_limit_minutes} minutes to begin.",
      type: "turn",
      title: "Your Turn to Start! 🎯",
      duration: 15000
    )

    # Also create a persistent notification
    first_participant.notifications.create!(
      message: "The story session has started! It's your turn to begin \"#{@story.title}\". You have #{@story.turn_time_limit_minutes} minutes.",
      notifiable: @story,
      notification_type: "turn_notification"
    )
  end

  def notify_story_creator_of_leave(leaving_user)
    # Use username as fallback if full_name is blank
    user_display_name = leaving_user.full_name.presence || leaving_user.username.presence || "A user"

    # Reload story to get accurate participant count
    @story.reload

    # Create notification for the story creator with accurate participant count
    @story.creator.notifications.create!(
      message: "#{user_display_name} has left your story \"#{@story.title}\". #{@story.participants.count}/#{@story.max_participants} participants now.",
      notifiable: @story,
      notification_type: "user_left"
    )

    # Toast notifications for leave handled by Participation model

    # Broadcast real-time updates to refresh the UI
    broadcast_story_updates_after_leave
  end


  def broadcast_story_updates_after_leave
    # Update the action buttons section for all viewers
    actions_html = ApplicationController.render(
      partial: "stories/action_buttons",
      locals: { story: @story, current_user: @story.creator }
    )

    Turbo::StreamsChannel.broadcast_replace_to(
      "story_#{@story.id}",
      target: "story_actions",
      html: actions_html
    )

    # Update the participants section for all viewers
    participants_html = ApplicationController.render(
      partial: "stories/participants_section",
      locals: { story: @story }
    )

    Turbo::StreamsChannel.broadcast_replace_to(
      "story_#{@story.id}",
      target: "participants_section",
      html: participants_html
    )

    # Update the stats section for all viewers
    stats_html = ApplicationController.render(
      partial: "stories/stats_section",
      locals: { story: @story }
    )

    Turbo::StreamsChannel.broadcast_replace_to(
      "story_#{@story.id}",
      target: "story_stats",
      html: stats_html
    )
  end

  def broadcast_pause_state_to_all_participants(paused:)
    story_session = @story.story_session
    return unless story_session

    toast_message = paused ?
      "The story session has been paused by #{current_user.name}. Contributions are disabled until the session is resumed." :
      "The story session has been resumed by #{current_user.name}. You can continue contributing!"
    toast_title = paused ? "Session Paused ⏸️" : "Session Resumed ▶️"
    toast_type = paused ? "warning" : "success"

    @story.participants.each do |participant|
      # Send toast notification to all OTHER participants
      if participant != current_user
        broadcast_toast_to_user(participant, toast_message, type: toast_type, title: toast_title, duration: 8000)

        # Create persistent notification
        participant.notifications.create!(
          message: toast_message,
          notifiable: @story,
          notification_type: paused ? "session_paused" : "session_resumed"
        )
      end

      # Broadcast updated contribution form (disabled when paused)
      form_html = ApplicationController.render(
        partial: "stories/contribution_form",
        locals: { story: @story, contribution: StoryContribution.new(story: @story), current_user: participant }
      )

      # Broadcast updated turn indicator (shows paused state)
      indicator_html = ApplicationController.render(
        partial: "stories/current_turn_indicator",
        locals: { story_session: story_session, current_user: participant }
      )

      # Broadcast updated chat header (shows paused badge + pause/resume button)
      header_html = ApplicationController.render(
        partial: "stories/chat_session_controls",
        locals: { story: @story, story_session: story_session, current_user: participant }
      )

      Turbo::StreamsChannel.broadcast_replace_to(
        "story_#{@story.id}_user_#{participant.id}",
        target: "new_contribution_form",
        html: form_html
      )

      Turbo::StreamsChannel.broadcast_replace_to(
        "story_#{@story.id}_user_#{participant.id}",
        target: "current_turn_indicator",
        html: indicator_html
      )

      Turbo::StreamsChannel.broadcast_replace_to(
        "story_#{@story.id}_user_#{participant.id}",
        target: "chat_session_controls",
        html: header_html
      )
    end
  end
end
