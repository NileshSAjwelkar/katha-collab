# Railway deployment configuration
# This file helps Railway understand how to deploy your Rails app

# Build command (Railway will run this during build phase)
build_command = "bundle install && bundle exec rails assets:precompile && bundle exec rails db:prepare"

# Start command (Railway will run this to start your app)
start_command = "bundle exec rails server -p $PORT -e production"

# Environment variables you need to set in Railway dashboard:
# - SECRET_KEY_BASE (use the generated secret below)
# - DATABASE_URL (Railway PostgreSQL will provide this automatically)
# - RAILS_ENV=production
# - RAILS_LOG_LEVEL=info

# Generated SECRET_KEY_BASE (copy this to Railway environment variables):
# 6c2ec318d94af87f541bfbd96d61150555e24a292bead0c1e0bcdfbce464bc067e8f990290012194b52435b7b17987c64048eb94c2de1c52dfc4e129f0bac507