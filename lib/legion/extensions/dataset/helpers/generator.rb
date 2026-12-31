# frozen_string_literal: true

module Legion
  module Extensions
    module Dataset
      module Helpers
        class Generator
          include Legion::Logging::Helper
          include Legion::JSON::Helper

          ROW_SCHEMA = {
            type:  'array',
            items: {
              type:       'object',
              properties: { input: { type: 'string' }.freeze, expected_output: { type: 'string' }.freeze }.freeze,
              required:   %w[input expected_output].freeze
            }.freeze
          }.freeze

          def generate(description:, count:, schema:, model:, **)
            # The optional LLM can start after Dataset has loaded.
            unless defined?(Legion::LLM::Helper)
              log.warn 'action=generate_dataset error=llm_unavailable'
              return { error: 'legion-llm is not available' }
            end
            extend Legion::LLM::Helper unless is_a?(Legion::LLM::Helper)
            unless llm_connected?
              log.warn 'action=generate_dataset error=llm_unavailable'
              return { error: 'legion-llm is not available' }
            end

            prompt = build_prompt(description: description, count: count, schema: schema)
            options = model ? { model: model } : {}
            log.unknown "action=llm_call source=lex-dataset operation=generate api=structured input_bytes=#{prompt.bytesize}"
            result = llm_structured(messages: [{ role: 'user', content: prompt }], schema: ROW_SCHEMA,
                                    caller: { extension: 'lex-dataset', operation: 'generate' }, **options)
            parse_rows(result: result)
          end

          def parse_rows(result:, **)
            unless result.is_a?(Hash) && result[:valid] == true && result[:data].is_a?(Array) && result[:data].all?(Hash)
              log.warn 'action=generate_dataset error=invalid_structured_rows'
              return { error: 'LLM did not return valid JSON dataset rows' }
            end

            unless result[:data].all? { |row| row.keys.all? { |key| key.is_a?(String) || key.is_a?(Symbol) } }
              return { error: 'LLM did not return valid JSON dataset rows' }
            end

            rows = result[:data].map { |row| row.transform_keys(&:to_sym) }
            unless rows.all? { |row| row[:input].is_a?(String) && row[:expected_output].is_a?(String) }
              log.warn 'action=generate_dataset error=invalid_row_fields'
              return { error: 'LLM did not return valid JSON dataset rows' }
            end

            rows.map { |row| { input: row[:input], expected_output: row[:expected_output] } }
          end

          def build_prompt(description:, count:, schema:, **)
            lines = ["You are a test case generator. Generate exactly #{count} test cases as a JSON array.",
                     'Each test case must have "input" and "expected_output" fields.', '', "Description: #{description}"]
            lines.push('', 'Schema guidance for inputs and outputs:', '', json_dump(schema)) if schema
            lines.push('', 'Respond ONLY with a valid JSON array, no other text.').join("\n")
          end
        end
      end
    end
  end
end
