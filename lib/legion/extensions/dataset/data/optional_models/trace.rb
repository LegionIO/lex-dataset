# frozen_string_literal: true

require 'legion/logging/helper'
require 'sequel'

module Legion
  module Extensions
    module Dataset
      module Data
        module Model
          # This optional relation is populated by the caller's trace producer.
          # lex-dataset never creates or changes its schema.
          # Native post-migration registration is exercised by cold-bootstrap/reconnect specs.
          # Exact lifecycle-unaware rule limitation: README.md, Lint rule limitations.
          class Trace < Sequel::Model(:traces) # rubocop:disable Legion/Framework/EagerSequelModel
            # The owner loads this class only after checking the optional table.
            # A reconnect may legitimately have no trace producer installed.
            self.require_valid_table = false
            include Legion::Logging::Helper

            def self.candidates(filters:, **)
              return nil unless Legion::Extensions::Dataset::Data::Model::Dataset.trace_source_available?

              query = dataset.naked
              query = query.where(span_kind: filters[:span_kind]) if filters[:span_kind]
              query = query.where(status: filters[:status]) if filters[:status]
              if filters[:time_range]
                cutoff = Time.now.utc - filters[:time_range]
                query = query.where { created_at >= cutoff }
              end
              query.reverse_order(:created_at).all
            end
          end
        end
      end
    end
  end
end
