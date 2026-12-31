# frozen_string_literal: true

require 'spec_helper'

RSpec.describe Legion::Extensions::Dataset do
  it 'keeps all runners local and exposes only the existing business operations' do
    expect(described_class.remote_invocable?).to be false
    expect(described_class.data_required?).to be true
    expect(Legion::Extensions::Dataset::Runners::Dataset.instance_methods(false)).to match_array(
      %i[create_dataset import_dataset export_dataset list_datasets get_dataset generate_dataset]
    )
    expect(Legion::Extensions::Dataset::Runners::Experiment.instance_methods(false)).to match_array(%i[run_experiment compare_experiments])
    expect(Legion::Extensions::Dataset::Runners::Sampling.instance_methods(false)).to eq([:sample_from_traces])
  end

  it 'has a version number' do
    expect(Legion::Extensions::Dataset::VERSION).not_to be_nil
  end

  it 'version is a string' do
    expect(Legion::Extensions::Dataset::VERSION).to be_a(String)
  end
end
