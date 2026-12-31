# frozen_string_literal: true

require 'legion/json'
require 'legion/logging/helper'
require 'sequel'

module Legion
  module Extensions
    module Dataset
      module Data
        module Model
          # Native post-migration registration is exercised by cold-bootstrap/reconnect specs.
          # Exact lifecycle-unaware rule limitation: README.md, Lint rule limitations.
          class ExperimentResult < Sequel::Model(:experiment_results) # rubocop:disable Legion/Framework/EagerSequelModel
            include Legion::Logging::Helper
            extend Legion::JSON::Helper

            def self.record_result(experiment_id:, row_index:, output:, eval_scores:, latency_ms:, passed:, **)
              insert(experiment_id: experiment_id, row_index: row_index, output: output.to_s,
                     eval_scores: json_dump(eval_scores), latency_ms: latency_ms, passed: passed)
            end
          end
        end
      end
    end
  end
end
