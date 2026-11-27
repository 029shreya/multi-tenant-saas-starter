source "https://rubygems.org"

ruby ">= 3.2"

# Provides the web and API controllers, database models, migrations, and mailers.
gem "rails", "~> 7.2.3"

# Runs the development and test databases locally without a database server.
gem "sqlite3", "~> 2.1"

# Connects Rails to the PostgreSQL database configured for production.
gem "pg", "~> 1.5"

# Serves the Rails app and handles HTTP requests.
gem "puma", "~> 7.0"

# Builds and serves the ActiveAdmin CSS and JavaScript assets through Rails.
gem "sprockets-rails"

# Scopes projects, invitations, and invoice receipts to the current workspace.
gem "acts_as_tenant", "~> 1.0"

# Handles account sign-in, browser sessions, password hashing, and password resets.
gem "devise", "~> 4.9"

# Issues and verifies signed bearer tokens for the versioned API.
gem "jwt", "~> 3.1"

# Enforces Owner, Admin, and Member permissions in the browser and API.
gem "cancancan", "~> 3.6"

# Provides the read-only workspace and user directory for super admins.
gem "activeadmin", "~> 3.4"

# Compiles the SCSS used by ActiveAdmin into CSS.
gem "sassc-rails"

# Integrates with Stripe test Checkout and the customer portal and verifies webhook signatures.
gem "stripe", "~> 16.0"

# Runs welcome, invitation, and invoice email jobs using a Redis-backed queue.
gem "sidekiq", "~> 7.3"

# Runs the automated tests for authentication, workspace isolation, permissions, and billing.
gem "minitest", "~> 5.0", group: :test
