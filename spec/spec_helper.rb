# frozen_string_literal: true

require 'bundler/setup'
require 'rspec'
require 'tmpdir'
require 'fileutils'

DATASET_SPEC_HOME = Dir.mktmpdir('lex-dataset-spec-')
DATASET_ORIGINAL_HOME = Dir.home
DATASET_ORIGINAL_DNS_BOOTSTRAP = ENV.fetch('LEGION_DNS_BOOTSTRAP', nil)
DATASET_ORIGINAL_MODE = ENV.fetch('LEGION_MODE', nil)
ENV['HOME'] = DATASET_SPEC_HOME
ENV['LEGION_DNS_BOOTSTRAP'] = 'false'
ENV['LEGION_MODE'] = 'infra'

Dir.chdir(DATASET_SPEC_HOME) do
  require 'legion/logging'
  require 'legion/settings'
  Legion::Logging.setup(level: 'fatal', log_file: File.join(DATASET_SPEC_HOME, 'spec.log'))
  Legion::Settings.load(config_dir: DATASET_SPEC_HOME)
  require 'legion/data'
  require 'legion/json'
  require 'legion/extensions/dataset'

  Legion::Settings.loader.settings[:data] = Legion::Data::Settings.default
  Legion::Settings[:data][:adapter] = 'sqlite'
  Legion::Settings[:data][:creds] = { database: File.join(DATASET_SPEC_HOME, 'dataset.sqlite3') }
  Legion::Settings[:data][:dev_mode] = true
  Legion::Settings[:data][:dev_fallback] = false
  Legion::Settings[:data][:local][:enabled] = false
  Legion::Settings[:data][:cache][:auto_enable] = false
  Legion::Data.setup_global
  Legion::Extensions::Dataset::Data.build
end

RSpec.configure do |config|
  config.expect_with :rspec do |expectations|
    expectations.include_chain_clauses_in_custom_matcher_descriptions = true
  end
  config.mock_with :rspec do |mocks|
    mocks.verify_partial_doubles = true
  end
  config.before do
    Legion::Extensions::Dataset::Data::Model::ExperimentResult.dataset.delete
    Legion::Extensions::Dataset::Data::Model::Experiment.dataset.delete
    Legion::Extensions::Dataset::Data::Model::DatasetRow.dataset.delete
    Legion::Extensions::Dataset::Data::Model::DatasetVersion.dataset.delete
    Legion::Extensions::Dataset::Data::Model::Dataset.dataset.delete
  end
  config.after(:suite) do
    Legion::Data.shutdown
    ENV['HOME'] = DATASET_ORIGINAL_HOME
    ENV['LEGION_DNS_BOOTSTRAP'] = DATASET_ORIGINAL_DNS_BOOTSTRAP
    ENV['LEGION_MODE'] = DATASET_ORIGINAL_MODE
    FileUtils.remove_entry(DATASET_SPEC_HOME)
  end
  config.shared_context_metadata_behavior = :apply_to_host_groups
  config.order = :random
  Kernel.srand config.seed
end
