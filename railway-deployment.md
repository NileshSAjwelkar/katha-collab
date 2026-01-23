# Railway deployment configuration
# This file helps Railway understand how to deploy your Rails app

# Railway will automatically detect this as a Rails app and use the railway.json config

# Environment variables you need to set in Railway dashboard:
# - SECRET_KEY_BASE (use the generated secret below)
# - DATABASE_URL (Railway PostgreSQL will provide this automatically)
# - RAILS_ENV=production
# - RAILS_LOG_LEVEL=info

# Generated SECRET_KEY_BASE (copy this to Railway environment variables):
# 6c2ec318d94af87f541bfbd96d61150555e24a292bead0c1e0bcdfbce464bc067e8f990290012194b52435b7b17987c64048eb94c2de1c52dfc4e129f0bac507

# Railway Configuration:
# - Build phase: Uses SECRET_KEY_BASE_DUMMY for asset precompilation
# - Runtime: Uses SECRET_KEY_BASE from environment variables
# - Database: Automatically handles PostgreSQL connection via DATABASE_URL