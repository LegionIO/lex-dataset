# frozen_string_literal: true

require 'legion/data'

module Legion
  module Extensions
    module Dataset
      module Data
        def self.build(**)
          root = File.expand_path('data', __dir__)
          Legion::Data::Migration.migrate_extension(path: File.join(root, 'migrations'),
                                                    namespace: 'Legion::Extensions::Dataset', name: 'dataset')
          require 'legion/extensions/dataset/data/models/dataset'
          require 'legion/extensions/dataset/data/models/dataset_version'
          require 'legion/extensions/dataset/data/models/dataset_row'
          require 'legion/extensions/dataset/data/models/experiment'
          require 'legion/extensions/dataset/data/models/experiment_result'
          [
            Legion::Extensions::Dataset::Data::Model::Dataset,
            Legion::Extensions::Dataset::Data::Model::DatasetVersion,
            Legion::Extensions::Dataset::Data::Model::DatasetRow,
            Legion::Extensions::Dataset::Data::Model::Experiment,
            Legion::Extensions::Dataset::Data::Model::ExperimentResult
          ].each { |model| Legion::Data::Models.bind_model(model: model) }
          if Legion::Extensions::Dataset::Data::Model::Dataset.trace_source_available?
            require 'legion/extensions/dataset/data/optional_models/trace'
            Legion::Data::Models.bind_model(model: Legion::Extensions::Dataset::Data::Model::Trace)
          end
          true
        end
      end
    end
  end
end
