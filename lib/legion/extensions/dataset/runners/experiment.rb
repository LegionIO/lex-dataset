# frozen_string_literal: true

module Legion
  module Extensions
    module Dataset
      module Runners
        module Experiment
          include Legion::Logging::Helper

          extend self

          def self.remote_invocable?
            false
          end

          def run_experiment(name:, dataset_name:, task_callable:, dataset_version: nil, evaluators: [], **)
            ds = get_dataset(name: dataset_name, version: dataset_version)
            return { error: ds[:error] } if ds[:error]

            exp_id = Legion::Extensions::Dataset::Data::Model::Experiment.start_experiment(
              name: name, dataset_version_id: ds[:version_id],
              evaluators: evaluators.map { |e| e.respond_to?(:name) ? e.name : e.to_s }
            )

            log.info "action=run_experiment experiment_id=#{exp_id} row_count=#{ds[:rows].size}"
            results = ds[:rows].map do |row|
              start_time = Time.now
              output = task_callable.call(row[:input])
              latency = ((Time.now - start_time) * 1000).round

              scores = evaluators.map do |evaluator|
                evaluator.evaluate(input: row[:input], output: output, expected: row[:expected_output])
              end

              passed = scores.empty? || scores.all? { |s| s[:passed] }
              log.debug "action=record_experiment_result experiment_id=#{exp_id} row_index=#{row[:row_index]} passed=#{passed} latency_ms=#{latency}"
              Legion::Extensions::Dataset::Data::Model::ExperimentResult.record_result(
                experiment_id: exp_id, row_index: row[:row_index],
                output: output, eval_scores: scores,
                latency_ms: latency, passed: passed
              )
              { row_index: row[:row_index], passed: passed, latency_ms: latency }
            end

            summary = Legion::Extensions::Dataset::Helpers::ExperimentSummary.build(results: results)
            Legion::Extensions::Dataset::Data::Model::Experiment.complete_experiment(id: exp_id, summary: summary)
            log.info "action=experiment_completed experiment_id=#{exp_id} passed=#{summary[:passed]} failed=#{summary[:failed]}"
            { experiment_id: exp_id, name: name, summary: summary }
          rescue Sequel::Error => e
            handle_exception(e, level: :error, handled: false, operation: :run_experiment)
            raise
          end

          def compare_experiments(exp1_name:, exp2_name:, **)
            log.debug 'action=compare_experiments'
            r1 = Legion::Extensions::Dataset::Data::Model::Experiment.results(name: exp1_name)
            r2 = Legion::Extensions::Dataset::Data::Model::Experiment.results(name: exp2_name)
            return { error: 'experiments_not_found' } unless r1 && r2

            pairs = r1.zip(r2).select { |a, b| a && b }
            regressions = pairs.select { |a, b| a[:passed] && !b[:passed] }.map { |a, _| a[:row_index] }
            improvements = pairs.select { |a, b| !a[:passed] && b[:passed] }.map { |_, b| b[:row_index] }

            { exp1: exp1_name, exp2: exp2_name, rows_compared: pairs.size,
              regressions: regressions, improvements: improvements,
              regression_count: regressions.size, improvement_count: improvements.size }
          end
        end
      end
    end
  end
end
