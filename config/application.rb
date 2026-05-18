require_relative "boot"

require "rails"
require "active_model/railtie"
require "active_record/railtie"
require "action_controller/railtie"
require "action_view/railtie"
require "rails/test_unit/railtie"

Bundler.require(*Rails.groups)

module AvaPatientMigration
  class Application < Rails::Application
    config.load_defaults 7.1
    config.time_zone = "Eastern Time (US & Canada)"
    config.active_record.schema_format = :ruby
  end
end
