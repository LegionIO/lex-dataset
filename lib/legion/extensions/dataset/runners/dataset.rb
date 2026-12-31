# frozen_string_literal: true

module Legion
  module Extensions
    module Dataset
      module Runners
        module Dataset
          include Legion::Logging::Helper

          extend self

          def self.remote_invocable?
            false
          end

          def create_dataset(name:, description: nil, rows: [], **)
            result = Legion::Extensions::Dataset::Data::Model::Dataset.create_dataset(name: name, description: description, rows: rows)
            log.info "action=create_dataset version=1 row_count=#{rows.size}"
            result
          rescue Sequel::Error => e
            handle_exception(e, level: :error, handled: false, operation: :create_dataset)
            raise
          end

          def import_dataset(name:, path:, format: 'json', description: nil, **)
            log.debug "action=import_dataset format=#{format}"
            rows = case format.to_s
                   when 'csv'   then Legion::Extensions::Dataset::Helpers::ImportExport.import_csv(path)
                   when 'jsonl' then Legion::Extensions::Dataset::Helpers::ImportExport.import_jsonl(path)
                   else Legion::Extensions::Dataset::Helpers::ImportExport.import_json(path)
                   end
            create_dataset(name: name, description: description, rows: rows)
          end

          def export_dataset(name:, path:, format: 'json', version: nil, **)
            dataset = get_dataset(name: name, version: version)
            return { error: dataset[:error] } if dataset[:error]

            rows = dataset[:rows]
            case format.to_s
            when 'csv'   then Legion::Extensions::Dataset::Helpers::ImportExport.export_csv(rows, path)
            when 'jsonl' then Legion::Extensions::Dataset::Helpers::ImportExport.export_jsonl(rows, path)
            else Legion::Extensions::Dataset::Helpers::ImportExport.export_json(rows, path)
            end
            log.info "action=export_dataset row_count=#{rows.size} format=#{format}"
            { exported: true, path: path, row_count: rows.size }
          end

          def list_datasets(**)
            log.debug 'action=list_datasets'
            Legion::Extensions::Dataset::Data::Model::Dataset.summaries
          end

          def get_dataset(name:, version: nil, **)
            result = Legion::Extensions::Dataset::Data::Model::Dataset.version(name: name, version: version)
            log.warn "action=get_dataset error=#{result[:error]}" if result[:error]
            log.debug "action=get_dataset version=#{result[:version]} row_count=#{result[:row_count]}" unless result[:error]
            result
          end

          def generate_dataset(name:, description:, count: 10, schema: nil, model: nil, **)
            rows = Legion::Extensions::Dataset::Helpers::Generator.new.generate(description: description, count: count, schema: schema, model: model)
            return { error: rows[:error] } if rows.is_a?(Hash) && rows[:error]

            result = create_dataset(name: name, description: description, rows: rows)
            result.merge(generated: true)
          end
        end
      end
    end
  end
end
