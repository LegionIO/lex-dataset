# frozen_string_literal: true

module Legion
  module Extensions
    module Dataset
      class Client
        include Legion::Extensions::Dataset::Runners::Dataset
        include Legion::Extensions::Dataset::Runners::Experiment
        include Legion::Extensions::Dataset::Runners::Sampling

        def initialize(db: nil, **)
          unless Legion::Extensions::Dataset::Data.const_defined?(:Model, false) &&
                 Legion::Extensions::Dataset::Data::Model.const_defined?(:Dataset, false)
            log.warn 'action=dataset_client error=models_uninitialized'
            raise ArgumentError, 'Deploy the dataset schema and load its named models after native shared Data setup before creating a Client'
          end

          owner = Legion::Extensions::Dataset::Data::Model::Dataset
          unless Legion::Data.connected? && owner.db.equal?(Legion::Data.connection)
            raise ArgumentError, 'Load the dataset named models for the active shared Data store before creating a Client'
          end

          return if db.nil? || db.equal?(owner.db)

          log.warn 'action=dataset_client error=store_mismatch'
          raise ArgumentError, 'db: must be the active lex-dataset store; deploy the schema and load the named models after native shared Data setup'
        end
      end
    end
  end
end
