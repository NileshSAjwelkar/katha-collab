# frozen_string_literal: true
ActiveAdmin.register_page "Dashboard" do
  menu priority: 1, label: proc { I18n.t("active_admin.dashboard") }

  content title: proc { I18n.t("active_admin.dashboard") } do
    # Key Metrics Row
    columns do
      column do
        panel "📊 Platform Overview" do
          div style: "display: flex; justify-content: space-between; align-items: center; margin: 20px 0;" do
            div style: "text-align: center;" do
              h3 User.count, style: "margin: 0; color: #2563eb; font-size: 2rem;"
              para "Total Users", style: "margin: 5px 0; color: #64748b;"
            end
            div style: "text-align: center;" do
              h3 Story.count, style: "margin: 0; color: #059669; font-size: 2rem;"
              para "Total Stories", style: "margin: 5px 0; color: #64748b;"
            end
            div style: "text-align: center;" do
              h3 StorySession.where(status: :active).count, style: "margin: 0; color: #dc2626; font-size: 2rem;"
              para "Active Sessions", style: "margin: 5px 0; color: #64748b;"
            end
            div style: "text-align: center;" do
              h3 StoryContribution.count, style: "margin: 0; color: #7c2d12; font-size: 2rem;"
              para "Total Contributions", style: "margin: 5px 0; color: #64748b;"
            end
          end
        end
      end
    end

    # Recent Activity Row
    columns do
      column do
        panel "📝 Recent Stories" do
          table_for Story.includes(:creator).limit(8).order(created_at: :desc) do
            column "Title" do |story|
              link_to story.title, admin_story_path(story)
            end
            column "Creator" do |story|
              link_to story.creator.username, admin_user_path(story.creator)
            end
            column "Status" do |story|
              status_tag story.status.humanize, class: story.status
            end
            column "Participants" do |story|
              "#{story.participants.count}/#{story.max_participants}"
            end
            column "Created" do |story|
              time_ago_in_words(story.created_at) + " ago"
            end
          end
          para link_to("View All Stories", admin_stories_path), style: "text-align: right; margin-top: 10px;"
        end
      end

      column do
        panel "💬 Recent Chat Activity" do
          table_for StoryContribution.includes(:user, :story).limit(8).order(created_at: :desc) do
            column "User" do |contribution|
              link_to contribution.user.username, admin_user_path(contribution.user)
            end
            column "Story" do |contribution|
              link_to truncate(contribution.story.title, length: 25), admin_story_path(contribution.story)
            end
            column "Content" do |contribution|
              truncate(contribution.content, length: 40)
            end
            column "Time" do |contribution|
              time_ago_in_words(contribution.created_at) + " ago"
            end
          end
          para link_to("View All Contributions", admin_story_contributions_path), style: "text-align: right; margin-top: 10px;"
        end
      end
    end

    # System Status Row  
    columns do
      column do
        panel "🎮 Active Sessions" do
          active_sessions = StorySession.includes(story: :creator).where(status: :active)
          if active_sessions.any?
            table_for active_sessions do
              column "Story" do |session|
                link_to session.story.title, admin_story_path(session.story)
              end
              column "Creator" do |session|
                link_to session.story.creator.username, admin_user_path(session.story.creator)
              end
              column "Current Turn" do |session|
                if session.current_turn
                  link_to session.current_turn.username, admin_user_path(session.current_turn)
                else
                  "None"
                end
              end
              column "Started" do |session|
                time_ago_in_words(session.started_at) + " ago"
              end
              column "Expires" do |session|
                if session.expires_at > Time.current
                  time_ago_in_words(session.expires_at) + " remaining"
                else
                  status_tag "Expired", class: "error"
                end
              end
            end
          else
            para "No active sessions currently.", style: "text-align: center; color: #64748b; margin: 20px 0;"
          end
          para link_to("View All Sessions", admin_story_sessions_path), style: "text-align: right; margin-top: 10px;"
        end
      end

      column do
        panel "👥 Recent User Activity" do
          table_for User.where("last_sign_in_at > ?", 7.days.ago).limit(8).order(last_sign_in_at: :desc) do
            column "Username" do |user|
              link_to user.username, admin_user_path(user)
            end
            column "Email" do |user|
              truncate(user.email, length: 25)
            end
            column "Stories Created" do |user|
              user.created_stories.count
            end
            column "Last Sign In" do |user|
              if user.last_sign_in_at
                time_ago_in_words(user.last_sign_in_at) + " ago"
              else
                "Never"
              end
            end
          end
          para link_to("View All Users", admin_users_path), style: "text-align: right; margin-top: 10px;"
        end
      end
    end

    # Notifications Panel
    columns do
      column do
        panel "🔔 Recent Notifications" do
          recent_notifications = Notification.includes(:user).limit(10).order(created_at: :desc)
          table_for recent_notifications do
            column "User" do |notification|
              link_to notification.user.username, admin_user_path(notification.user)
            end
            column "Type" do |notification|
              status_tag notification.notification_type.humanize, class: notification.notification_type
            end
            column "Message" do |notification|
              truncate(notification.message, length: 60)
            end
            column "Status" do |notification|
              if notification.read_at
                status_tag "Read", class: "ok"
              else
                status_tag "Unread", class: "error"
              end
            end
            column "Time" do |notification|
              time_ago_in_words(notification.created_at) + " ago"
            end
          end
          para link_to("View All Notifications", admin_notifications_path), style: "text-align: right; margin-top: 10px;"
        end
      end
    end
  end
end
