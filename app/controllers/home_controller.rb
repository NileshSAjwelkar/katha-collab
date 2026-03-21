class HomeController < ApplicationController
  before_action :authenticate_user!, only: [ :index ]

  def index
    if user_signed_in?
      @user_stories = current_user.created_stories.recent.limit(5)
      @participating_stories = Story.joins(:participations)
                                   .where(participations: { user_id: current_user.id })
                                   .where.not(creator_id: current_user.id)
                                   .recent
                                   .limit(5)
      @recent_notifications = current_user.notifications.recent.limit(5)
      @stats = calculate_user_stats
    end
  end

  private

  def calculate_user_stats
    {
      total_stories_created: current_user.created_stories.count,
      total_stories_participated: current_user.participations.count,
      total_contributions: current_user.story_contributions.count,
      total_collaborators: User.joins(:participations)
                              .joins("INNER JOIN participations p2 ON users.id = p2.user_id")
                              .where("p2.story_id IN (
                                SELECT DISTINCT story_id FROM participations WHERE user_id = ?
                              )", current_user.id)
                              .where.not(id: current_user.id)
                              .distinct
                              .count
    }
  end
end
