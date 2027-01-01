# frozen_string_literal: true

module Legion
  module Extensions
    module Dataset
      module Helpers
        module ExperimentSummary
          extend self

          def build(results:, **)
            { total: results.size, passed: results.count { |row| row[:passed] }, failed: results.count { |row| !row[:passed] },
              avg_latency_ms: results.empty? ? 0 : (results.sum { |row| row[:latency_ms] } / results.size).round }
          end
        end
      end
    end
  end
end
