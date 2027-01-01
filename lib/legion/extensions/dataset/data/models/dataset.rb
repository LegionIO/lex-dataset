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
          class Dataset < Sequel::Model(:datasets) # rubocop:disable Legion/Framework/EagerSequelModel
            extend Legion::Logging::Helper

            def self.create_dataset(name:, description: nil, rows: [], **)
              dataset_id = insert(name: name, description: description, created_at: Time.now.utc)
              Legion::Extensions::Dataset::Data::Model::DatasetVersion.create_version(dataset_id: dataset_id, rows: rows)
              { created: true, name: name, version: 1, row_count: rows.size }
            end

            def self.summaries(**)
              all.map do |record|
                latest = Legion::Extensions::Dataset::Data::Model::DatasetVersion.latest(dataset_id: record[:id])
                { name: record[:name], description: record[:description],
                  latest_version: latest && latest[:version], row_count: latest ? latest[:row_count] : 0 }
              end
            end

            def self.version(name:, version: nil, **)
              record = first(name: name)
              return { error: 'not_found' } unless record

              selected = Legion::Extensions::Dataset::Data::Model::DatasetVersion.selected(dataset_id: record[:id], version: version)
              return { error: 'version_not_found' } unless selected

              { name: name, version: selected[:version], version_id: selected[:id], row_count: selected[:row_count],
                rows: Legion::Extensions::Dataset::Data::Model::DatasetRow.rows(version_id: selected[:id]) }
            end

            def self.trace_source_available?(**)
              unless db.table_exists?(:traces)
                log.debug 'action=trace_source_check status=absent'
                return false
              end

              required = { span_kind: :string, input: :string, status: :string, created_at: :datetime }
              actual = db.schema(:traces).to_h
              compatible = required.all? { |name, type| actual[name] && actual[name][:type] == type }
              log.debug 'action=trace_source_check status=incompatible' unless compatible
              compatible
            end

            def self.trace_candidates(filters:, **)
              return nil unless trace_source_available? && Legion::Extensions::Dataset::Data::Model.const_defined?(:Trace, false)

              Legion::Extensions::Dataset::Data::Model::Trace.candidates(filters: filters)
            end
          end
        end
      end
    end
  end
end
