class StoryContributionsChannel < ApplicationCable::Channel
  def subscribed
    story = Story.find(params[:story_id])
    stream_for story
  end

  def unsubscribed
    # Any cleanup needed when channel is unsubscribed
  end

  # Method to broadcast contribution data to all subscribers
  def self.broadcast_contribution(story, contribution)
    broadcast_to(
      story,
      {
        contribution: {
          id: contribution.id,
          content: contribution.content,
          user_name: contribution.user.name,
          created_at: contribution.created_at.strftime("%I:%M %p")
        }
      }
    )
  end
end