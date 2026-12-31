# frozen_string_literal: true

source 'https://rubygems.org'
gemspec

# Use the verified CI companion or the ordinary original workspace checkout.
dataset_data_path = File.expand_path('.ci-dependencies/legion-data', __dir__)
dataset_data_path = File.expand_path('../../legion-data', __dir__) unless File.directory?(dataset_data_path)
gem 'legion-data', path: dataset_data_path if File.directory?(dataset_data_path)

group :development do
  gem 'legion-llm', '= 0.16.41'
  gem 'rspec', '~> 3.0'
  gem 'rubocop', '~> 1.0'
  gem 'rubocop-legion', '~> 0.1'
  gem 'sequel', '~> 5.0'
  gem 'sqlite3', force_ruby_platform: true
end
