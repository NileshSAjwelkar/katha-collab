# Database Configuration

This Rails application uses different databases for different environments:

## Development & Test
- **Database**: SQLite
- **Location**: Local files in `storage/` directory
- **Purpose**: Easy local development without external dependencies
- **Files**:
  - `storage/development.sqlite3` - Development database
  - `storage/test.sqlite3` - Test database

## Staging & Production
- **Database**: PostgreSQL
- **Location**: External database server (Railway, Heroku, etc.)
- **Purpose**: Production-ready database with better performance and scalability
- **Configuration**: Uses `DATABASE_URL` environment variable

## Environment Variables Required for Production/Staging

```bash
DATABASE_URL=postgresql://user:password@host:port/database
CACHE_DATABASE_URL=postgresql://user:password@host:port/cache_database  # Optional
QUEUE_DATABASE_URL=postgresql://user:password@host:port/queue_database  # Optional  
CABLE_DATABASE_URL=postgresql://user:password@host:port/cable_database  # Optional
```

## Running in Different Environments

```bash
# Development (SQLite)
bundle exec rails server

# Test (SQLite)  
RAILS_ENV=test bundle exec rails test

# Staging (PostgreSQL)
RAILS_ENV=staging bundle exec rails server

# Production (PostgreSQL)
RAILS_ENV=production bundle exec rails server
```

## Database Setup

### Development
```bash
bundle exec rails db:create
bundle exec rails db:migrate
bundle exec rails db:seed
```

### Production/Staging
The cloud provider (Railway, Heroku, etc.) will handle database creation.
Just run migrations:
```bash
bundle exec rails db:migrate
```