# frozen_string_literal: true

require 'legion/logging/helper'
require 'sequel'

module Legion
  module Extensions
    module Dataset
      module Data
        module Model
          # Native post-migration registration is exercised by cold-bootstrap/reconnect specs.
          # Exact lifecycle-unaware rule limitation: README.md, Lint rule limitations.
          class DatasetRow < Sequel::Model(:dataset_rows) # rubocop:disable Legion/Framework/EagerSequelModel
            include Legion::Logging::Helper

            def self.rows(version_id:, **)
              where(version_id: version_id).order(:row_index).select_map(%i[row_index input expected_output]).map do |index, input, expected|
                { row_index: index, input: input, expected_output: expected }
              end
            end
          end
        end
      end
    end
  end
end
