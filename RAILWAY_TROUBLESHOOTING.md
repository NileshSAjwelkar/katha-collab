# Railway Deployment Troubleshooting

## Common Issues and Solutions

### 1. "1/1 replicas never became healthy"

This error means Railway cannot start your application. Check the following:

#### Required Environment Variables
Ensure these are set in Railway dashboard:
```
SECRET_KEY_BASE=6c2ec318d94af87f541bfbd96d61150555e24a292bead0c1e0bcdfbce464bc067e8f990290012194b52435b7b17987c64048eb94c2de1c52dfc4e129f0bac507
RAILS_ENV=production
DATABASE_URL=<automatically set by Railway PostgreSQL service>
```

#### Health Check
- Railway checks `/up` endpoint
- Ensure health check timeout is sufficient (300 seconds)
- Server must bind to `0.0.0.0:$PORT`

#### Database Setup
- Add PostgreSQL service in Railway
- Ensure `DATABASE_URL` is automatically connected
- Database is prepared before server starts

### 2. Database Connection Issues

If database connection fails:
```bash
# Check if DATABASE_URL is properly formatted
postgresql://username:password@hostname:port/database_name

# Verify PostgreSQL service is running
# Check Railway logs for connection errors
```

### 3. Asset Compilation Issues

If assets fail to compile:
- `SECRET_KEY_BASE_DUMMY` is used during build
- Real `SECRET_KEY_BASE` is used at runtime
- Assets are precompiled during build phase

### 4. Server Binding Issues

Ensure server binds to correct interface:
```bash
# Correct (binds to all interfaces)
rails server -p $PORT -b 0.0.0.0

# Wrong (binds only to localhost)
rails server -p $PORT
```

## Debugging Steps

### 1. Check Railway Logs
Look for specific error messages in Railway deployment logs

### 2. Verify Environment Variables
Ensure all required variables are set correctly

### 3. Test Health Check Locally
```bash
# Start production server locally
RAILS_ENV=production SECRET_KEY_BASE=test DATABASE_URL=sqlite3:storage/production.sqlite3 bundle exec rails server

# Test health check
curl http://localhost:3000/up
```

### 4. Check Database Connectivity
```bash
# Test database connection
RAILS_ENV=production bundle exec rails runner "puts ActiveRecord::Base.connection.execute('SELECT 1')"
```

## Railway Configuration Files

- `railway.json` - Railway deployment configuration
- `Procfile` - Process definitions for Railway
- `bin/railway-start` - Startup script with validation
- `config/environments/production.rb` - Production environment settings