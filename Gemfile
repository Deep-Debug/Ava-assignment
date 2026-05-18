source "https://rubygems.org"

ruby ">= 3.2.0"

gem "rails", "~> 7.1.0"
gem "sqlite3", "~> 1.7"
gem "puma", ">= 5.0"
gem "sprockets-rails"
gem "bootsnap", require: false
gem "csv"
gem "fiddle"
gem "tzinfo-data", platforms: %i[windows jruby]

group :production do
  gem "pg", "~> 1.5"
end

group :development, :test do
  gem "debug", platforms: %i[mri windows]
end

group :test do
  gem "capybara"
  gem "minitest", "~> 5.25"
  gem "selenium-webdriver"
end
