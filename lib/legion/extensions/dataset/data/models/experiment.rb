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
          class Experiment < Sequel::Model(:experiments) # rubocop:disable Legion/Framework/EagerSequelModel
            include Legion::Logging::Helper
            extend Legion::JSON::Helper

            def self.start_experiment(name:, dataset_version_id:, evaluators:, **)
              insert(name: name, dataset_version_id: dataset_version_id,
                     eval_config: json_dump(evaluators), status: 'running', created_at: Time.now.utc)
            end

            def self.complete_experiment(id:, summary:, **)
              where(id: id).update(status: 'completed', summary: json_dump(summary), completed_at: Time.now.utc)
            end

            def self.results(name:, **)
              record = first(name: name)
              return nil unless record

              Legion::Extensions::Dataset::Data::Model::ExperimentResult.where(experiment_id: record[:id]).order(:row_index).naked.all
            end
          end
        end
      end
    end
  end
end
