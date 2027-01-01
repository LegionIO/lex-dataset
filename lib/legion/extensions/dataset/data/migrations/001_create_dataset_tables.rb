# frozen_string_literal: true

# Sequel removes this top-level migration constant after loading the file.
class CreateLegionDatasetTables < Sequel::Migration
  def up
    validate_existing_tables!
    create_datasets unless table_exists?(:datasets)
    create_versions unless table_exists?(:dataset_versions)
    create_rows unless table_exists?(:dataset_rows)
    create_experiments unless table_exists?(:experiments)
    create_results unless table_exists?(:experiment_results)
  end

  def down
    raise Sequel::Error, 'Retain dataset history and reconcile its original store before schema removal'
  end

  def expected_columns
    {
      datasets:           { id: :integer, name: :string, description: :string, created_at: :datetime },
      dataset_versions:   { id: :integer, dataset_id: :integer, version: :integer, row_count: :integer,
                          content_hash: :string, created_at: :datetime },
      dataset_rows:       { id: :integer, version_id: :integer, row_index: :integer, input: :string,
                      expected_output: :string, metadata: :string },
      experiments:        { id: :integer, name: :string, dataset_version_id: :integer, eval_config: :string,
                     status: :string, summary: :string, created_at: :datetime, completed_at: :datetime },
      experiment_results: { id: :integer, experiment_id: :integer, row_index: :integer, output: :string,
                            eval_scores: :string, latency_ms: :integer, passed: :boolean }
    }
  end

  def required_columns
    { datasets: %i[name], dataset_versions: %i[dataset_id version], dataset_rows: %i[version_id row_index input],
      experiments: %i[name dataset_version_id], experiment_results: %i[experiment_id row_index] }
  end

  def references
    { dataset_versions: %i[dataset_id datasets], dataset_rows: %i[version_id dataset_versions],
      experiments: %i[dataset_version_id dataset_versions], experiment_results: %i[experiment_id experiments] }
  end

  def validate_existing_tables!
    # Check every existing table before any schema writes. Preserve the
    # externally provisioned owner data or require explicit reconciliation.
    expected_columns.each do |table, columns|
      next unless table_exists?(table)

      actual = schema(table).to_h
      valid = valid_columns?(table: table, expected: columns, actual: actual)
      valid &&= valid_reference?(table: table) if references.key?(table)
      valid &&= indexes(table).values.any? { |index| index[:columns] == [:name] && index[:unique] } if table == :datasets
      next if valid

      raise Sequel::Error, "Existing #{table} does not match the lex-dataset schema; reconcile the original store before migration"
    end
  end

  def valid_columns?(table:, expected:, actual:, **)
    return false unless actual.keys.sort == expected.keys.sort && expected.all? { |column, type| actual[column][:type] == type }
    return false unless actual[:id][:primary_key] && valid_nullability?(table: table, columns: actual)
    return false unless valid_storage_types?(table: table, columns: actual)

    actual.all? { |column, metadata| column == :id || !metadata[:primary_key] }
  end

  def valid_storage_types?(table:, columns:, **)
    texts = { datasets: %i[description], dataset_rows: %i[input expected_output metadata],
              experiments: %i[eval_config summary], experiment_results: %i[output eval_scores] }
    widths = { datasets: { name: 255 }, dataset_versions: { content_hash: 64 }, experiments: { name: 255, status: 20 } }
    defaults = { dataset_versions: { row_count: 0 }, experiments: { status: 'pending' } }
    text_matches = texts.fetch(table, []).all? { |column| columns[column][:db_type].match?(/text|clob/i) }
    width_matches = widths.fetch(table, {}).all? do |column, width|
      metadata = columns[column]
      length = metadata[:max_length] || metadata[:db_type][/\d+/]&.to_i
      length == width
    end
    text_matches && width_matches && defaults.fetch(table, {}).all? { |column, value| columns[column][:ruby_default] == value }
  end

  def valid_nullability?(table:, columns:, **)
    columns.all? do |column, metadata|
      expected_null = column != :id && !required_columns.fetch(table).include?(column)
      metadata[:allow_null] == expected_null
    end
  end

  def valid_reference?(table:, **)
    column, target = references.fetch(table)
    allowed_actions = [nil, :no_action, :restrict]
    foreign_key_list(table).any? do |key|
      key[:columns] == [column] && key[:table].to_sym == target && (key[:key].nil? || key[:key] == [:id]) &&
        allowed_actions.include?(key[:on_delete]) && allowed_actions.include?(key[:on_update])
    end
  end

  def create_datasets
    create_table(:datasets) do
      primary_key :id
      String :name, null: false, unique: true, size: 255
      String :description, text: true
      DateTime :created_at
    end
  end

  def create_versions
    create_table(:dataset_versions) do
      primary_key :id
      foreign_key :dataset_id, :datasets, null: false
      Integer :version, null: false
      Integer :row_count, default: 0
      String :content_hash, size: 64
      DateTime :created_at
    end
  end

  def create_rows
    create_table(:dataset_rows) do
      primary_key :id
      foreign_key :version_id, :dataset_versions, null: false
      Integer :row_index, null: false
      String :input, text: true, null: false
      String :expected_output, text: true
      String :metadata, text: true
    end
  end

  def create_experiments
    create_table(:experiments) do
      primary_key :id
      String :name, null: false, size: 255
      foreign_key :dataset_version_id, :dataset_versions, null: false
      String :eval_config, text: true
      String :status, default: 'pending', size: 20
      String :summary, text: true
      DateTime :created_at
      DateTime :completed_at
    end
  end

  def create_results
    create_table(:experiment_results) do
      primary_key :id
      foreign_key :experiment_id, :experiments, null: false
      Integer :row_index, null: false
      String :output, text: true
      String :eval_scores, text: true
      Integer :latency_ms
      TrueClass :passed
    end
  end
end
