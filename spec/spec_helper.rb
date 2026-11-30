# frozen_string_literal: true
require "yaml"

# Imposta il livello di verbosità a nil per disabilitare i warning di Ruby
$VERBOSE = nil

app_yml = File.expand_path("../config/application.yml", __dir__)
if File.exist?(app_yml)
  cfg = YAML.safe_load(File.read(app_yml), aliases: true) || {}
  env_cfg = cfg[ENV["RAILS_ENV"].to_s].is_a?(Hash) ? cfg[ENV["RAILS_ENV"].to_s] : {}
  disabled = ENV["DISABLE_TESTS"] || env_cfg["DISABLE_TESTS"] || cfg["DISABLE_TESTS"]

  abort("ERRORE: Esecuzione dei test bloccata da config/application.yml.") if disabled.to_s == "true"
end

RSpec.configure do |config|
  config.color = true
  config.expect_with :rspec do |expectations|
    expectations.include_chain_clauses_in_custom_matcher_descriptions = true
  end

  config.mock_with :rspec do |mocks|
    mocks.verify_partial_doubles = true
  end

  config.shared_context_metadata_behavior = :apply_to_host_groups
  config.filter_run_when_matching :focus
  config.example_status_persistence_file_path = ".rspec-failures"

  if config.files_to_run.one?
    config.default_formatter = "doc"
  end

  config.profile_examples = 10
  config.order = :random
  Kernel.srand config.seed
end
