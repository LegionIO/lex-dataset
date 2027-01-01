# frozen_string_literal: true

require 'spec_helper'

RSpec.describe Legion::Extensions::Dataset::Data do
  let(:namespace) { 'Legion::Extensions::Dataset' }
  let(:migrations) { File.expand_path('../../../../../lib/legion/extensions/dataset/data/migrations', __dir__) }

  it 'validates compatible externally provisioned tables without replacing data or IDs' do
    client = Legion::Extensions::Dataset::Client.new
    client.create_dataset(name: 'preprovisioned', rows: [{ input: 'preserved' }])
    before = client.get_dataset(name: 'preprovisioned')
    Legion::Data::Model::Extension.where(namespace: namespace).update(schema_version: 0)
    described_class.build
    expect(Legion::Extensions::Dataset::Client.new.get_dataset(name: 'preprovisioned')).to eq(before)
  end

  it 'refuses an incompatible existing table without changing the caller schema' do
    Legion::Data.connection.alter_table(:datasets) { add_column :unexpected, String }
    Legion::Data::Model::Extension.where(namespace: namespace).update(schema_version: 0)
    expect { described_class.build }.to raise_error(Sequel::Error, /Existing datasets does not match/)
    expect(Legion::Data.connection.schema(:datasets).map(&:first)).to include(:unexpected)
  ensure
    Legion::Data.connection.alter_table(:datasets) { drop_column :unexpected }
    Legion::Data::Model::Extension.where(namespace: namespace).update(schema_version: 1)
    described_class.build
  end

  it 'refuses destructive rollback and retains persisted rows' do
    client = Legion::Extensions::Dataset::Client.new
    client.create_dataset(name: 'retained', rows: [{ input: 'keep' }])
    expect do
      Legion::Data::Migration.migrate_extension(path: migrations, namespace: namespace, name: 'dataset', target: 0)
    end.to raise_error(Sequel::Error, /Retain dataset history/)
    expect(client.get_dataset(name: 'retained')[:rows].first[:input]).to eq('keep')
  end
end
