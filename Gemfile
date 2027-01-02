source "https://rubygems.org"

gem "rails", "~> 8.1.4"
gem "propshaft"
gem "pg", "~> 1.1"
gem "sqlite3", "~> 2.1", require: false
gem "puma", ">= 5.0"
gem "importmap-rails"
gem "turbo-rails"
gem "stimulus-rails"
gem "bootsnap", require: false

# Passwords for signing in to the CMS.
gem "bcrypt"

# Posts and pages are written in Markdown.
gem "commonmarker"

# Uploaded images: resizing, and storage in Laravel Cloud's bucket.
gem "image_processing", "~> 2.3"
gem "ruby-vips", require: false
gem "aws-sdk-s3", require: false

group :development, :test do
  gem "debug", platforms: %i[ mri windows ], require: "debug/prelude"
  gem "bundler-audit", require: false
  gem "brakeman", require: false
  gem "rubocop-rails-omakase", require: false
end

group :development do
  gem "web-console"
end
