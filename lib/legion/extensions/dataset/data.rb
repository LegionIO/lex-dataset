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
          Legion::Data::Models.load_extension(path: File.join(root, 'models'), namespace: 'Legion::Extensions::Dataset::Data::Model')
          if Legion::Extensions::Dataset::Data::Model::Dataset.trace_source_available?
            Legion::Data::Models.load_extension(path: File.join(root, 'optional_models'), namespace: 'Legion::Extensions::Dataset::Data::Model')
          end
          true
        end
      end
    end
  end
end
