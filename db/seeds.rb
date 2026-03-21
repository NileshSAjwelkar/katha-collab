# This file should ensure the existence of records required to run the application in every environment (production,
# development, test). The code here should be idempotent so that it can be executed at any point in every environment.
# The data can then be loaded with the bin/rails db:seed command (or created alongside the database with db:setup).
#
# Example:
#
#   ["Action", "Comedy", "Drama", "Horror"].each do |genre_name|
#     MovieGenre.find_or_create_by!(name: genre_name)
#   end

# Only run seeds in development environment
return unless Rails.env.development?

puts "🌱 Seeding database..."

# Create admin user
AdminUser.find_or_create_by!(email: 'admin@example.com') do |admin|
  admin.password = 'password'
  admin.password_confirmation = 'password'
end

# Create sample users
puts "👤 Creating sample users..."

users_data = [
  { email: 'alice@example.com', username: 'alice_writer', password: 'password123' },
  { email: 'bob@example.com', username: 'bob_author', password: 'password123' },
  { email: 'charlie@example.com', username: 'charlie_novelist', password: 'password123' },
  { email: 'diana@example.com', username: 'diana_storyteller', password: 'password123' },
  { email: 'eve@example.com', username: 'eve_poet', password: 'password123' }
]

users = []
users_data.each do |user_data|
  user = User.find_or_create_by!(email: user_data[:email]) do |user|
    user.username = user_data[:username]
    user.password = user_data[:password]
    user.password_confirmation = user_data[:password]
  end
  users << user
end

# Get or create the first user as the main creator
main_user = users.first

# Create sample stories
puts "📚 Creating sample stories..."

stories_data = [
  {
    title: "The Enchanted Forest Adventure",
    description: "A magical journey through a forest filled with mystical creatures and ancient secrets.",
    genre: "Fantasy",
    theme: "Adventure",
    opening_line: "Deep in the heart of the Whispering Woods, where sunlight filtered through emerald leaves...",
    max_participants: 4,
    session_duration_minutes: 60,
    turn_time_limit_minutes: 5,
    status: "draft"
  },
  {
    title: "Cyber Sleuth: Digital Detective",
    description: "In a futuristic city, a detective solves crimes in the digital realm.",
    genre: "Sci-Fi",
    theme: "Mystery",
    opening_line: "The neon glow of Neo-Tokyo reflected off the rain-slicked streets as Detective Chen logged into the Neural Network...",
    max_participants: 3,
    session_duration_minutes: 45,
    turn_time_limit_minutes: 3,
    status: "open_for_participants"
  },
  {
    title: "Echoes of the Past",
    description: "A historical drama spanning generations of a family's legacy.",
    genre: "Historical Fiction",
    theme: "Family Saga",
    opening_line: "The old photograph trembled in Margaret's weathered hands as she gazed at the faces from 1920s...",
    max_participants: 5,
    session_duration_minutes: 90,
    turn_time_limit_minutes: 10,
    status: "in_progress"
  },
  {
    title: "The Last Stand",
    description: "Post-apocalyptic survival story in a world reclaimed by nature.",
    genre: "Dystopian",
    theme: "Survival",
    opening_line: "The radio crackled with static before going silent forever, marking the end of the last human transmission...",
    max_participants: 4,
    session_duration_minutes: 30,
    turn_time_limit_minutes: 2,
    status: "completed"
  }
]

stories = []
stories_data.each do |story_data|
  story = Story.find_or_create_by!(title: story_data[:title]) do |story|
    story.assign_attributes(story_data)
    story.creator = main_user
  end
  stories << story
end

# Create participations
puts "👥 Creating participations..."

# Store participant mappings for later use
story_participants = {}

# Add participants to stories
participations_data = [
  [stories[0], [users[0], users[1], users[2]], :participant],
  [stories[1], [users[1], users[3]], :participant],
  [stories[2], [users[0], users[2], users[3], users[4]], :participant],
  [stories[3], [users[1], users[2], users[4]], :participant]
]

participations_data.each do |story, participants, role|
  story_participants[story.id] = participants.dup
  participants.each do |user|
    Participation.find_or_create_by!(story: story, user: user) do |participation|
      participation.role = role
      participation.joined_at = Time.current
    end
  end
end

# Make main_user a moderator for some stories
Participation.find_or_create_by!(story: stories[1], user: main_user) do |participation|
  participation.role = :moderator
  participation.joined_at = Time.current
end

# Reload stories to ensure participations are loaded
stories.each(&:reload)

# Create story sessions for in-progress stories
puts "⏳ Creating story sessions..."

if stories[2].in_progress?
  StorySession.find_or_create_by!(story: stories[2]) do |session|
    session.status = :active
    session.started_at = 2.hours.ago
    session.expires_at = 1.hour.from_now
    session.current_turn = story_participants[stories[2].id].first
  end
end

# Create story contributions
puts "✍️ Creating story contributions..."

contributions_data = [
  {
    story: stories[2],
    user: story_participants[stories[2].id].first,
    content: "The old lighthouse stood like a sentinel against the crashing waves, its beacon long extinguished. Sarah pulled her coat tighter as she approached the rusted door.",
    position: 1
  },
  {
    story: stories[2],
    user: story_participants[stories[2].id][1],
    content: "The door creaked open with a mournful groan, revealing a spiral staircase that disappeared into darkness. She hesitated for only a moment before stepping inside.",
    position: 2
  },
  {
    story: stories[3],
    user: story_participants[stories[3].id].first,
    content: "The journal's pages were yellowed with age, filled with entries from someone who had lived in the ruins decades ago. Each entry revealed more about the catastrophe that had befallen humanity.",
    position: 1
  },
  {
    story: stories[3],
    user: story_participants[stories[3].id][1],
    content: "Among the debris, Maya found a photograph of a family standing in front of the very building she was now exploring. The back read: 'Last day at the office - September 15th.' That was three days before the Great Silence.",
    position: 2
  }
]

contributions_data.each do |contribution_data|
  StoryContribution.find_or_create_by!(
    story: contribution_data[:story],
    user: contribution_data[:user],
    position: contribution_data[:position]
  ) do |contribution|
    contribution.content = contribution_data[:content]
  end
end

# Create sample characters
puts "🎭 Creating sample characters..."

characters_data = [
  {
    name: "Captain Elena Rodriguez",
    description: "A seasoned explorer with a mysterious past and unmatched courage.",
    story: stories[0],
    creator: main_user
  },
  {
    name: "Detective Marcus Chen",
    description: "Tech-savvy investigator who navigates both physical and digital worlds.",
    story: stories[1],
    creator: users[1]
  },
  {
    name: "Sarah Mitchell",
    description: "Historian uncovering family secrets in old photographs.",
    story: stories[2],
    creator: users[0]
  }
]

characters_data.each do |character_data|
  Character.find_or_create_by!(
    name: character_data[:name],
    story: character_data[:story]
  ) do |character|
    character.description = character_data[:description]
    character.creator = character_data[:creator]
  end
end

# Create sample notifications
puts "🔔 Creating sample notifications..."

notifications_data = [
  {
    message: "Alice joined your story \"The Enchanted Forest Adventure\"!",
    notification_type: "user_joined",
    user: main_user,
    notifiable: stories[0]
  },
  {
    message: "Your story \"Echoes of the Past\" is ready to start!",
    notification_type: "ready_to_start",
    user: main_user,
    notifiable: stories[2]
  },
  {
    message: "Bob contributed to \"The Last Stand\"",
    notification_type: "contribution_added",
    user: main_user,
    notifiable: stories[3]
  }
]

notifications_data.each do |notification_data|
  Notification.find_or_create_by!(
    message: notification_data[:message],
    user: notification_data[:user],
    notifiable: notification_data[:notifiable]
  ) do |notification|
    notification.notification_type = notification_data[:notification_type]
  end
end

puts "✅ Database seeding completed!"
puts ""
puts "📊 Summary:"
puts "   - #{User.count} users created"
puts "   - #{Story.count} stories created"
puts "   - #{Participation.count} participations created"
puts "   - #{StoryContribution.count} story contributions created"
puts "   - #{Character.count} characters created"
puts "   - #{Notification.count} notifications created"
puts ""
puts "🔐 Login credentials:"
puts "   Admin: admin@example.com / password"
puts "   Users: alice@example.com, bob@example.com, etc. / password123"