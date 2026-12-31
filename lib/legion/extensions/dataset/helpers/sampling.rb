# frozen_string_literal: true

module Legion
  module Extensions
    module Dataset
      module Helpers
        module Sampling
          extend self

          def apply(traces:, strategy:, sample_size:, **)
            case strategy.to_sym
            when :random then sample_size ? traces.sample(sample_size) : traces.shuffle
            when :error_biased then error_biased(traces: traces, size: sample_size)
            when :stratified then stratified(traces: traces, size: sample_size)
            else sample_size ? traces.first(sample_size) : traces
            end
          end

          def error_biased(traces:, size:, **)
            return traces unless size

            errors, successes = traces.partition { |trace| trace[:status] == 'error' }
            half = size / 2
            (errors.first(half) + successes.first(size - half)).first(size)
          end

          def stratified(traces:, size:, **)
            return traces unless size

            groups = traces.group_by { |trace| trace[:span_kind] }
            per_group = [size / [groups.size, 1].max, 1].max
            groups.values.flat_map { |group| group.first(per_group) }.first(size)
          end
        end
      end
    end
  end
end
