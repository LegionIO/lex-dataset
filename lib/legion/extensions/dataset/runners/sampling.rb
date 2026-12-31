# frozen_string_literal: true

module Legion
  module Extensions
    module Dataset
      module Runners
        module Sampling
          include Legion::Logging::Helper

          extend self

          def self.remote_invocable?
            false
          end

          def sample_from_traces(dataset_name:, source: :legion_data, filters: {},
                                 sample_size: nil, strategy: :recent, **)
            raise ArgumentError, "unknown trace source: #{source}" unless source == :legion_data

            traces = Legion::Extensions::Dataset::Data::Model::Dataset.trace_candidates(filters: filters)
            if traces.nil?
              log.warn 'action=sample_from_traces error=trace_source_unavailable'
              return { error: 'trace_source_unavailable' }
            end
            log.debug "action=sample_from_traces strategy=#{strategy} candidates=#{traces.size} sample_size=#{sample_size}"

            sampled = Legion::Extensions::Dataset::Helpers::Sampling.apply(traces: traces, strategy: strategy, sample_size: sample_size)
            rows = sampled.map { |t| { input: t[:input], expected_output: nil, metadata: t[:span_kind] } }
            create_dataset(name: dataset_name, rows: rows)
          end
        end
      end
    end
  end
end
