class StoriesController < ApplicationController
  before_action :authenticate_user!
  before_action :set_story, only: [ :show, :edit, :update, :destroy, :join, :leave, :start_session, :end_session, :chat ]
  before_action :ensure_owner, only: [ :edit, :update, :destroy, :start_session ]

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
      
      # Notify story owner about new participant joining
      notify_story_owner_of_join(current_user)
      
      respond_to do |format|
        format.html do
          # Send success toast to the joining user
          flash[:notice] = "Successfully joined the story!"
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
          render turbo_stream: turbo_stream.append("toast_container", "
            <script>
              if (window.showToast) {
                window.showToast('Unable to join this story.', 'Error', 'error', 5000);
              }
            </script>
          ")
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

        # Also notify the session starter
        broadcast_toast_to_user(
          current_user,
          "Story session started successfully! All participants have been notified.",
          type: "success",
          title: "Session Started! 🚀",
          duration: 6000
        )

        flash_success("Story session started successfully!", "Session Started! 🚀")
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
      flash_error("Need at least 2 participants to start the session.", "Cannot Start Session")
      redirect_to @story
    end
  end

  def end_session
    @story_session = @story.story_session

    unless @story_session&.active?
      redirect_to @story, alert: "No active session to end."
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
    # First send a standard toast notification to ensure it works
    broadcast_toast_to_user(
      participant,
      "#{current_user.name} started the story session for \"#{@story.title}\"! Click to join the live session.",
      type: "turn",
      title: "Session Started! 🚀",
      duration: 12000
    )

    # Also create enhanced toast with redirect capability using Manual JS system
    toast_script = "
      <script>
        if (window.showToast) {
          // Create custom toast with redirect button
          const message = '#{j("The story session for \"#{@story.title}\" has started!")}';
          const chatUrl = '#{j(chat_story_path(@story))}';
          
          // Show the toast
          window.showToast(message + ' <br><button onclick=\"window.location.href=\\'' + chatUrl + '\\';\" class=\"mt-2 px-3 py-1 bg-blue-600 text-white rounded hover:bg-blue-700 text-sm\">Join Session</button>', 'Session Started! 🚀', 'info', 15000);
        }
      </script>
    "

    Turbo::StreamsChannel.broadcast_append_to(
      "user_#{participant.id}_notifications",
      target: "toast_container",
      html: toast_script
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

    # Enhanced notification for the first turn participant using Manual JS system
    toast_script = "
      <script>
        if (window.showToast) {
          // Create custom toast for first turn with redirect button
          const message = '#{j("The story session has started and it's YOUR TURN! You have #{@story.turn_time_limit_minutes} minutes to begin.")}';
          const chatUrl = '#{j(chat_story_path(@story))}';
          
          // Show the toast with redirect button
          window.showToast(message + ' <br><button onclick=\"window.location.href=\\'' + chatUrl + '\\';\" class=\"mt-2 px-3 py-1 bg-green-600 text-white rounded hover:bg-green-700 text-sm font-medium\">Start Writing!</button>', 'Your Turn to Start! 🎯', 'success', 20000);
        }
      </script>
    "

    Turbo::StreamsChannel.broadcast_append_to(
      "user_#{first_participant.id}_notifications",
      target: "toast_container",
      html: toast_script
    )

    # Also create a persistent notification
    first_participant.notifications.create!(
      message: "The story session has started! It's your turn to begin \"#{@story.title}\". You have #{@story.turn_time_limit_minutes} minutes.",
      notifiable: @story,
      notification_type: "turn_notification"
    )
  end

  def notify_story_creator_of_leave(leaving_user)
    # Create notification for the story creator
    @story.creator.notifications.create!(
      message: "#{leaving_user.full_name} has left your story \"#{@story.title}\". #{@story.participants_count}/#{@story.max_participants} participants now.",
      notifiable: @story,
      notification_type: "user_left"
    )

    # Send real-time toast notification to story creator
    broadcast_toast_to_user(
      @story.creator,
      "#{leaving_user.full_name} left \"#{@story.title}\". #{@story.participants_count}/#{@story.max_participants} participants now.",
      type: "warning",
      title: "Participant Left 👋",
      duration: 5000
    )

    # Send toast notifications to all remaining participants (excluding creator)
    remaining_participants = @story.participants.where.not(id: @story.creator.id)
    remaining_participants.each do |participant|
      broadcast_toast_to_user(
        participant,
        "#{leaving_user.full_name} left the story \"#{@story.title}\".",
        type: "info",
        title: "Member Left 👋",
        duration: 4000
      )
    end

    # Broadcast real-time updates to refresh the UI
    broadcast_story_updates_after_leave
  end

  def notify_story_owner_of_join(joining_user)
    # Don't notify if the owner is joining their own story
    return if @story.creator == joining_user
    
    # Create notification for the story creator
    @story.creator.notifications.create!(
      message: "#{joining_user.full_name} has joined your story \"#{@story.title}\". #{@story.participants_count}/#{@story.max_participants} participants now.",
      notifiable: @story,
      notification_type: "user_joined"
    )

    # Send real-time JS Info toast notification to story creator
    toast_script = "
      <script>
        if (window.showInfoToast) {
          window.showInfoToast('#{j("#{joining_user.full_name} joined your story \"#{@story.title}\"! #{@story.participants_count}/#{@story.max_participants} participants now.")}', 'New Participant! 🎉', 6000);
        }
      </script>
    "

    Turbo::StreamsChannel.broadcast_append_to(
      "user_#{@story.creator.id}_notifications",
      target: "toast_container",
      html: toast_script
    )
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
end
