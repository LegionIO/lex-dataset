# frozen_string_literal: true

require 'spec_helper'

RSpec.describe Legion::Extensions::Dataset::Runners::Dataset do
  let(:client) { Legion::Extensions::Dataset::Client.new }

  describe '.remote_invocable?' do
    it 'exists as a singleton method' do
      expect(described_class).to respond_to(:remote_invocable?)
    end

    it 'returns false to force local dispatch' do
      expect(described_class.remote_invocable?).to be false
    end
  end

  describe '#create_dataset' do
    it 'creates a dataset with rows' do
      result = client.create_dataset(
        name: 'test',
        rows: [{ input: 'q1', expected_output: 'a1' }, { input: 'q2', expected_output: 'a2' }]
      )
      expect(result[:created]).to be true
      expect(result[:row_count]).to eq(2)
      expect(result[:version]).to eq(1)
    end
  end

  describe 'native storage ownership' do
    it 'does not migrate, load or rebind models during client construction' do
      expect(Legion::Data::Migration).not_to receive(:migrate_extension)
      expect(Legion::Data::Models).not_to receive(:load_extension)
      expect(Legion::Extensions::Dataset::Client.new).to be_a(Legion::Extensions::Dataset::Client)
    end

    it 'accepts only the exact active legacy store and retains no connection' do
      client_with_legacy_store = Legion::Extensions::Dataset::Client.new(db: Legion::Data.connection)
      expect(client_with_legacy_store.create_dataset(name: 'legacy', rows: [{ input: 'x' }])[:created]).to be true
      expect(client_with_legacy_store.instance_variables).not_to include(:@db)
      detached = Sequel.sqlite(File.join(DATASET_SPEC_HOME, 'dataset.sqlite3'))
      expect { Legion::Extensions::Dataset::Client.new(db: detached) }.to raise_error(ArgumentError, /active lex-dataset store/)
    ensure
      detached&.disconnect
    end

    it 'propagates a row failure and preserves the native writes already completed' do
      expect { client.create_dataset(name: 'partial', rows: [{ input: 'written' }, nil]) }.to raise_error(NoMethodError)
      dataset = Legion::Extensions::Dataset::Data::Model::Dataset.first(name: 'partial')
      version = Legion::Extensions::Dataset::Data::Model::DatasetVersion.latest(dataset_id: dataset[:id])
      expect(Legion::Extensions::Dataset::Data::Model::DatasetRow.rows(version_id: version[:id])).to eq(
        [{ row_index: 0, input: 'written', expected_output: nil }]
      )
    end

    it 'reopens the same persisted records through the active native Data owner' do
      original = Legion::Extensions::Dataset::Client.new
      original.create_dataset(name: 'reopened', rows: [{ input: 'retained', expected_output: 'answer' }])
      version_id = original.get_dataset(name: 'reopened')[:version_id]
      Legion::Data.shutdown
      Legion::Data.setup_global
      Legion::Extensions::Dataset::Data.build
      expect(Legion::Extensions::Dataset::Data::Model::Dataset.db).to equal(Legion::Data.connection)
      expect(original.get_dataset(name: 'reopened')[:version_id]).to eq(version_id)
      reopened = Legion::Extensions::Dataset::Client.new
      expect(reopened.get_dataset(name: 'reopened')).to include(version_id: version_id, row_count: 1)
      expect(reopened.get_dataset(name: 'reopened')[:rows].first).to include(input: 'retained', expected_output: 'answer')
    end
  end

  describe '#get_dataset' do
    before do
      client.create_dataset(name: 'ds', rows: [{ input: 'hello', expected_output: 'world' }])
    end

    it 'returns dataset with rows' do
      result = client.get_dataset(name: 'ds')
      expect(result[:name]).to eq('ds')
      expect(result[:rows].size).to eq(1)
      expect(result[:rows].first[:input]).to eq('hello')
    end

    it 'returns error for missing dataset' do
      result = client.get_dataset(name: 'missing')
      expect(result[:error]).to eq('not_found')
    end
  end

  describe '#list_datasets' do
    it 'returns all datasets' do
      client.create_dataset(name: 'a', rows: [{ input: 'x' }])
      client.create_dataset(name: 'b', rows: [{ input: 'y' }])
      result = client.list_datasets
      expect(result.size).to eq(2)
    end
  end

  describe '#import_dataset and #export_dataset' do
    let(:tmpdir) { Dir.mktmpdir }

    after { FileUtils.rm_rf(tmpdir) }

    it 'does not export a missing dataset as a successful empty file' do
      path = File.join(tmpdir, 'missing.json')
      expect(client.export_dataset(name: 'missing', path: path)).to eq(error: 'not_found')
      expect(File.exist?(path)).to be false
    end

    it 'round-trips via JSON' do
      path = File.join(tmpdir, 'data.json')
      File.write(path, Legion::JSON.dump([{ input: 'a', expected_output: 'b' }]))

      client.import_dataset(name: 'imported', path: path, format: 'json')
      result = client.get_dataset(name: 'imported')
      expect(result[:rows].first[:input]).to eq('a')

      export_path = File.join(tmpdir, 'export.json')
      client.export_dataset(name: 'imported', path: export_path)
      expect(File.exist?(export_path)).to be true
    end
  end
end
