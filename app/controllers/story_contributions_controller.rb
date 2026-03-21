class StoryContributionsController < ApplicationController
  before_action :authenticate_user!
  before_action :set_story
  before_action :ensure_participant
  before_action :ensure_current_turn, only: [ :create ]

  def create
    @contribution = @story.story_contributions.build(contribution_params)
    @contribution.user = current_user

    respond_to do |format|
      if @contribution.save
        # --- Turbo Stream Chat Broadcast ---
        Turbo::StreamsChannel.broadcast_append_to(
          "story_#{@story.id}_chat",
          target: "contributions",
          html: ApplicationController.render(
            partial: "stories/contribution",
            locals: { contribution: @contribution, sender: current_user }
          )
        )

        # Remove the "No contributions yet" placeholder if present
        Turbo::StreamsChannel.broadcast_remove_to(
          "story_#{@story.id}_chat",
          target: "no_contributions_placeholder"
        )

        # --- Broadcast contribution to StoryContributionsChannel for real-time updates ---
        broadcast_contribution(@contribution)

        # --- Toast Notification to All Other Participants ---
        other_participants = @story.participants.where.not(id: current_user.id)
        other_participants.each do |participant|
          toast_html = '<div data-toast-trigger data-toast-message="A new message was added to the chat!" data-toast-title="New Message" data-toast-type="info" data-toast-duration="4000" style="display:none"></div>'
          Turbo::StreamsChannel.broadcast_append_to(
            "user_#{participant.id}_notifications",
            target: "toast_container",
            html: toast_html
          )
        end

        # Create notifications for other participants (persistent)
        create_contribution_notifications(@contribution)

        # Advance to next participant's turn
        @story.story_session&.advance_turn!

        # Send turn notification to the next participant
        send_turn_notification

        # Broadcast updated turn UI to all participants on the chat page
        broadcast_turn_ui_to_all_participants

        format.turbo_stream do
          render turbo_stream: [
            # Update the current turn indicator
            turbo_stream.replace("current_turn_indicator", partial: "stories/current_turn_indicator", locals: { story_session: @story.story_session, current_user: current_user }),
            # Update the participants list to show who's turn it is
            turbo_stream.replace("participants_list", partial: "stories/participants_list", locals: { participants: @story.participants, story_session: @story.story_session }),
            # Clear the form (replace since partial includes wrapper div)
            turbo_stream.replace("new_contribution_form", partial: "stories/contribution_form", locals: { story: @story, contribution: StoryContribution.new(story: @story), current_user: current_user }),
            # Show success toast
            turbo_stream.append("toast_container", partial: "shared/toast", locals: {
              message: "Your contribution has been added!",
              title: "Success",
              type: "success"
            })
          ]
        end

        format.html { redirect_to chat_story_path(@story), notice: "Your contribution has been added!" }
      else
        @story_session = @story.story_session
        @contributions = @story.story_contributions.includes(:user).ordered
        @new_contribution = @contribution
        @participants = @story.participants.includes(:participations)

        format.turbo_stream do
          render turbo_stream: turbo_stream.replace(
            "new_contribution_form",
            partial: "stories/contribution_form",
            locals: { story: @story, contribution: @contribution, current_user: current_user }
          )
        end

        format.html { render "stories/chat", status: :unprocessable_entity }
      end
    end
  end

  def destroy
    @contribution = @story.story_contributions.find(params[:id])

    if @contribution.user == current_user || @story.creator == current_user
      @contribution.destroy
      redirect_to chat_story_path(@story), notice: "Contribution removed."
    else
      redirect_to chat_story_path(@story), alert: "You can only delete your own contributions."
    end
  end

  private

  def set_story
    @story = Story.find(params[:story_id])
  end

  def ensure_participant
    unless current_user.is_participating_in?(@story)
      redirect_to @story, alert: "You must be a participant to contribute to this story."
    end
  end

  def ensure_current_turn
    unless current_user.can_contribute_to?(@story)
      redirect_to chat_story_path(@story), alert: "It is not your turn to contribute."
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
        notification_type: "story_contribution"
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
      notification_type: "turn_notification"
    )

    # Broadcast turn notification to the next participant
    broadcast_turn_notification(next_participant)
  end

  def broadcast_contribution(contribution)
    # Broadcast to all participants in the story via StoryContributionsChannel
    StoryContributionsChannel.broadcast_contribution(@story, contribution)
  end

  def broadcast_turn_notification(user)
    # Broadcast turn notification via ActionCable using data-attribute trigger
    message = ERB::Util.html_escape("It's your turn to add to \"#{@story.title}\"! You have #{@story.turn_time_limit_minutes} minutes to contribute.")
    title = ERB::Util.html_escape("Your Turn!")
    toast_html = "<div data-toast-trigger data-toast-message=\"#{message}\" data-toast-title=\"#{title}\" data-toast-type=\"turn\" data-toast-duration=\"10000\" style=\"display:none\"></div>"
    Turbo::StreamsChannel.broadcast_append_to(
      "user_#{user.id}_notifications",
      target: "toast_container",
      html: toast_html
    )
  end

  def broadcast_turn_ui_to_all_participants
    story_session = @story.story_session
    return unless story_session

    @story.participants.each do |participant|
      # Render the contribution form for this specific participant
      form_html = ApplicationController.render(
        partial: "stories/contribution_form",
        locals: { story: @story, contribution: StoryContribution.new(story: @story), current_user: participant }
      )

      # Render the turn indicator for this specific participant
      indicator_html = ApplicationController.render(
        partial: "stories/current_turn_indicator",
        locals: { story_session: story_session, current_user: participant }
      )

      # Render the participants list (same for everyone)
      participants_html = ApplicationController.render(
        partial: "stories/participants_list",
        locals: { participants: @story.participants, story_session: story_session }
      )

      # Broadcast to the per-user channel on the chat page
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
        target: "participants_list",
        html: participants_html
      )
    end
  end
end
