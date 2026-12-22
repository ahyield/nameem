source "https://rubygems.org"

ruby "4.0.10"

# Bundle edge Rails instead: gem "rails", github: "rails/rails", branch: "main" # YOLO
gem "rails", github: "rails/rails", branch: "main"

# The modern asset pipeline for Rails [https://github.com/rails/propshaft]
gem "propshaft"

# Use mysql as the database for Active Record
gem "mysql2"

# Use the Puma web server [https://github.com/puma/puma]
gem "puma"

# Use JavaScript with ESM import maps [https://github.com/rails/importmap-rails]
gem "importmap-rails"

# Hotwire's SPA-like page accelerator [https://turbo.hotwired.dev]
gem "turbo-rails"

# Hotwire's modest JavaScript framework [https://stimulus.hotwired.dev]
gem "stimulus-rails"

# Use Tailwind CSS [https://github.com/rails/tailwindcss-rails]
gem "font-awesome-rails"
gem "rails_heroicon", require: false # loaded by config/initializers/rails_heroicon.rb
gem "tailwindcss-rails", "~> 3.3.1"

gem "bcrypt"

gem "pundit"

# Reduces boot times through caching; required in config/boot.rb
gem "bootsnap", require: false

gem "aws-sdk-s3"

gem "rexml"

gem "mysql-binuuid-rails"

gem "pagy"

gem "rails-i18n"

gem "friendly_id"
gem "name_of_person"

gem "image_processing", ">= 1.13"
gem "mini_magick"
gem "ruby-vips", require: false # loaded by Active Storage when it processes images

gem "premailer-rails" # inlines email CSS and adds plain-text parts
gem "resend"

gem "dotenv-rails"

gem "meta-tags"

gem "flipper"

# Background with solid queue
gem "mission_control-jobs"
gem "solid_queue"

gem "english"

gem "turnstile-captcha", require: "turnstile"

gem "thruster"

group :development, :test do
  gem "debug", platforms: %i[mri windows]
  # Pinned to the fix for matching mails edge Rails enqueues with keyword arguments (rspec/rspec-rails#2957).
  # Switch back to the released gem once a version after 8.1.0 ships.
  gem "rspec-rails", github: "rspec/rspec-rails", ref: "43483d68b8"

  gem "factory_bot_rails"
end

group :development, :rubocop do
  # Use console on exceptions pages [https://github.com/rails/web-console]
  gem "web-console"

  gem "brakeman", require: false
  gem "bundler-audit", require: false
  gem "erb_lint", require: false
  gem "rack-mini-profiler"
  gem "rubocop", "~> 1.92", require: false
  gem "rubocop-lsp", "~> 0.1.6"
  gem "rubocop-rails", require: false
  gem "rubocop-rspec", require: false

  gem "rubocop-performance", require: false

  gem "letter_opener"
end

group :test do
  gem "faker"
  gem "rails-controller-testing"
  gem "shoulda-matchers"
  gem "simplecov", require: false
  gem "simplecov-console", require: false
  gem "simplecov-lcov", require: false
  gem "timecop"
  gem "undercover", require: false
  gem "webmock"
end
