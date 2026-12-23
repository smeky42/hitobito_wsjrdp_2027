# frozen_string_literal: true

# The specs delete data, so they must not run in the development database. The name is selected as in
# config/database.yml of the core.
test_db_name = ENV["RAILS_TEST_DB_NAME"] || ENV["RAILS_DB_NAME"] || "hitobito_test"
unless test_db_name.include?("test")
  abort "Refusing to run specs: #{test_db_name} is not a test database. Set RAILS_TEST_DB_NAME."
end

load File.expand_path("../../app_root.rb", __FILE__)
ENV["BUNDLE_GEMFILE"] ||= File.expand_path("../../Gemfile", __FILE__)

require File.join(ENV["APP_ROOT"], "spec", "spec_helper.rb")

RSpec.configure do |config|
  config.fixture_paths = [File.expand_path("../fixtures", __FILE__)]
end

# Requires supporting ruby files with custom matchers and macros, etc,
# in spec/support/ and its subdirectories.
Dir[HitobitoWsjrdp2027::Wagon.root.join("spec/support/**/*.rb")].sort.each { |f| require f }
