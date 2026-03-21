# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

This is a Ruby on Rails 8.1 application for collaborative storytelling. Users can create stories, invite others to participate, and contribute to stories in turns during timed sessions.

## Key Components

- **Stories**: Core entity representing collaborative storytelling sessions
- **Participations**: Links users to stories with roles (participant/moderator)
- **Story Sessions**: Manages active storytelling sessions with turn-based contributions
- **Story Contributions**: Individual text contributions from users during sessions
- **Notifications**: Real-time notifications for story events
- **Characters**: Character entities that can be associated with stories

## Common Development Commands

### Setup and Running
- `bin/setup` - Install dependencies, set up database, and start development server
- `bin/dev` - Start development server with Foreman (runs web server and CSS watcher)
- `bin/rails server` - Start Rails development server only

### Testing
- `bin/rails test` - Run unit and integration tests
- `bin/rails test:system` - Run system/feature tests
- `bin/ci` - Run complete CI suite locally (style checks, security audits, tests)

### Code Quality and Security
- `bin/rubocop` - Run Ruby style checker
- `bin/brakeman` - Run security vulnerability scanner
- `bin/bundler-audit` - Check for vulnerable gems
- `bin/importmap audit` - Check for vulnerable JavaScript dependencies

### Database
- `bin/rails db:migrate` - Run pending database migrations
- `bin/rails db:reset` - Reset database to fresh state
- `bin/rails db:seed` - Load seed data

## Architecture Structure

### Backend (Ruby on Rails)
- **Models**: Found in `app/models/`
  - `Story`: Main entity with participations, sessions, contributions
  - `Participation`: Join table between users and stories with role management
  - `StorySession`: Manages active storytelling sessions with timing
  - `StoryContribution`: Individual text contributions during sessions
  - `Notification`: Persistent notifications for users
- **Controllers**: Found in `app/controllers/`
  - `StoriesController`: Primary controller managing story lifecycle
  - `ApplicationController`: Base controller with shared functionality
- **Views**: Found in `app/views/` using ERB templates

### Frontend (Hotwire/Turbo + Stimulus)
- **JavaScript**: Found in `app/javascript/`
  - Uses Stimulus controllers for interactive behavior
  - Implements a dual toast notification system:
    1. Manual JS Toast system (global window functions)
    2. Stimulus-based toast controller
  - Both systems share identical styling and behavior
- **CSS**: Uses Tailwind CSS with configuration in `config/tailwind.config.js`

### Real-time Features
- **Turbo Streams**: Used for real-time UI updates (toasts, story state changes)
- **ActionCable**: WebSocket connections for real-time notifications
- **Broadcasting**: Controllers broadcast updates to story participants via Turbo Streams

## Notification Systems

There are two complementary notification systems:
1. **Persistent Notifications**: Stored in database (`Notification` model) for historical tracking
2. **Real-time Toasts**: Immediate visual feedback using either Manual JS or Stimulus controllers

Both systems support multiple toast types (success, error, warning, info, turn) with consistent styling.

## Key Patterns and Conventions

- **Authorization**: Handled through `before_action :authenticate_user!` and role checking methods
- **Real-time Updates**: Implemented using Turbo Streams channels with namespaced identifiers
- **Toast Notifications**: Available through both global JS functions and Stimulus controllers
- **Story States**: Managed through enum status values (draft, open_for_participants, in_progress, completed, cancelled)
- **Session Management**: Automatic expiration and turn-based progression

## Deployment
- Uses Kamal for deployment (`gem "kamal"`)
- Configured for Docker container deployment
- Solid suite gems for caching, queuing, and websockets (solid_cache, solid_queue, solid_cable)

## Additional Development Information

### Application Entry Points
- Main application root: `HomeController#index` (accessible without authentication)
- Stories section: `StoriesController` (requires authentication)
- Admin interface: ActiveAdmin at `/admin` (requires admin authentication)

### Key Routes
- `/stories` - Main stories index and creation
- `/stories/:id` - Individual story viewing
- `/stories/:id/chat` - Collaborative story writing interface
- `/notifications` - User notifications management
- `/examples` - Toast notification system examples

### Authentication System
- Uses Devise for user authentication
- Separate authentication for admin users (ActiveAdmin)
- Role-based access control through Participation roles (participant/moderator)

### Real-time Architecture
- ActionCable for WebSocket connections
- Turbo Streams for UI updates
- Custom broadcasting methods in controllers for notifications
- Channel-based subscriptions for user-specific notifications

### Toast Notification Implementation Details
The application implements a dual notification system for maximum flexibility:
1. **Manual JS System**: Global window functions (`showToast`, `showSuccessToast`, etc.) available throughout the application
2. **Stimulus Controller System**: Declarative approach using data attributes and Stimulus controllers

Both systems share identical visual styling and behavior, ensuring consistency across the application.

### Development Environment
- Uses Foreman via `bin/dev` to run both web server and CSS watcher
- SQLite for development/test databases
- PostgreSQL for production/staging environments
- Tailwind CSS for styling with hot reloading