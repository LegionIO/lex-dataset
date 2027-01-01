# frozen_string_literal: true

require 'legion/logging/helper'
require 'legion/json'
require 'legion/extensions/dataset/version'
require 'legion/extensions/dataset/data'
require 'legion/extensions/dataset/helpers/import_export'
require 'legion/extensions/dataset/helpers/generator'
require 'legion/extensions/dataset/helpers/experiment_summary'
require 'legion/extensions/dataset/helpers/sampling'
require 'legion/extensions/dataset/runners/dataset'
require 'legion/extensions/dataset/runners/experiment'
require 'legion/extensions/dataset/runners/sampling'
require 'legion/extensions/dataset/client'

module Legion
  module Extensions
    module Dataset
      extend Legion::Extensions::Core if Legion::Extensions.const_defined?(:Core, false)

      # data/migrations/001_create_dataset_tables.rb is exercised by the native schema specs.
      # Existing reminder false positive: https://github.com/LegionIO/rubocop-legion/issues/6
      def self.data_required? # rubocop:disable Legion/Extension/DataRequiredWithoutMigrations
        true
      end

      def self.remote_invocable?
        false
      end
    end
  end
end
