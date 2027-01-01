# frozen_string_literal: true

require 'csv'
require 'legion/json'
require 'legion/logging/helper'

module Legion
  module Extensions
    module Dataset
      module Helpers
        module ImportExport
          include Legion::Logging::Helper
          include Legion::JSON::Helper

          extend self

          def import_csv(path, **)
            log.debug 'action=import_csv'
            rows = []
            CSV.foreach(path, headers: true, header_converters: :symbol) do |row|
              rows << { input: row[:input], expected_output: row[:expected_output], metadata: row[:metadata] }
            end
            rows
          end

          def import_json(path, **)
            log.debug 'action=import_json'
            data = json_load(File.read(path))
            raise ArgumentError, 'Dataset JSON must contain an array of rows' unless data.is_a?(Array)

            data
          end

          def import_jsonl(path, **)
            log.debug 'action=import_jsonl'
            File.readlines(path).map { |line| json_load(line.strip) }
          end

          def export_csv(rows, path, **)
            log.debug 'action=export_csv'
            CSV.open(path, 'w', headers: %w[input expected_output metadata], write_headers: true) do |csv|
              rows.each { |row| csv << [row[:input], row[:expected_output], row[:metadata]] }
            end
          end

          def export_json(rows, path, **)
            log.debug 'action=export_json'
            File.write(path, json_dump(rows))
          end

          def export_jsonl(rows, path, **)
            log.debug 'action=export_jsonl'
            File.open(path, 'w') do |f|
              rows.each { |row| f.puts(json_generate(row)) }
            end
          end
        end
      end
    end
  end
end
