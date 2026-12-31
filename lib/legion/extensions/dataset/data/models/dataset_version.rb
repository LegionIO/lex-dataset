# frozen_string_literal: true

require 'openssl'
require 'legion/logging/helper'
require 'sequel'

module Legion
  module Extensions
    module Dataset
      module Data
        module Model
          # Native post-migration registration is exercised by cold-bootstrap/reconnect specs.
          # Exact lifecycle-unaware rule limitation: README.md, Lint rule limitations.
          class DatasetVersion < Sequel::Model(:dataset_versions) # rubocop:disable Legion/Framework/EagerSequelModel
            include Legion::Logging::Helper

            def self.create_version(dataset_id:, rows:, **)
              version = (where(dataset_id: dataset_id).max(:version) || 0) + 1
              version_id = insert(dataset_id: dataset_id, version: version, row_count: rows.size,
                                  content_hash: OpenSSL::Digest.new('SHA256').hexdigest(rows.to_s), created_at: Time.now.utc)
              rows.each_with_index do |row, index|
                Legion::Extensions::Dataset::Data::Model::DatasetRow.insert(
                  version_id: version_id, row_index: index, input: row[:input].to_s,
                  expected_output: row[:expected_output]&.to_s, metadata: row[:metadata]&.to_s
                )
              end
              version_id
            end

            def self.latest(dataset_id:, **)
              where(dataset_id: dataset_id).reverse_order(:version).first
            end

            def self.selected(dataset_id:, version: nil, **)
              version ? first(dataset_id: dataset_id, version: version) : latest(dataset_id: dataset_id)
            end
          end
        end
      end
    end
  end
end
