# frozen_string_literal: true

require 'spec_helper'
require 'legion/llm'

RSpec.describe Legion::Extensions::Dataset::Runners::Dataset, '#generate_dataset' do
  let(:client) { Legion::Extensions::Dataset::Client.new }
  let(:rows) { [{ input: 'hello', expected_output: 'HELLO' }, { input: 'world', expected_output: 'WORLD' }] }

  before do
    allow(Legion::LLM).to receive(:started?).and_return(true)
    allow(Legion::LLM).to receive(:structured).and_return({ valid: true, data: rows })
    allow(Legion::LLM).to receive(:chat).and_raise('Unexpected alternate inference call')
  end

  it 'uses the real native helper and persists structured rows' do
    expect(Legion::LLM).to receive(:structured).once.with(
      hash_including(schema: Legion::Extensions::Dataset::Helpers::Generator::ROW_SCHEMA,
                     caller: { extension: 'lex-dataset', operation: 'generate' })
    ).and_return({ valid: true, data: rows })
    result = client.generate_dataset(name: 'generated', description: 'greet inputs')
    expect(result).to include(generated: true, created: true, name: 'generated', version: 1, row_count: 2)
    expect(client.get_dataset(name: 'generated')[:rows].first).to include(input: 'hello', expected_output: 'HELLO')
  end

  it 'retains the explicit model, description, count and schema guidance' do
    expect(Legion::LLM).to receive(:structured).with(hash_including(model: 'example-model')) do |**request|
      expect(request[:messages].first[:content]).to include('5', 'greet inputs', 'Schema guidance', 'field')
      { valid: true, data: rows }
    end
    client.generate_dataset(name: 'model', description: 'greet inputs', count: 5,
                            schema: { field: 'string' }, model: 'example-model', task_id: 123)
  end

  it 'leaves native model selection intact when model is omitted' do
    expect(Legion::LLM).to receive(:structured) do |**request|
      expect(request).not_to have_key(:model)
      { valid: true, data: rows }
    end
    client.generate_dataset(name: 'default-model', description: 'inputs')
  end

  it 'accepts native structured data with string keys' do
    allow(Legion::LLM).to receive(:structured).and_return({ valid: true, data: [{ 'input' => 'x', 'expected_output' => 'y' }] })
    expect(client.generate_dataset(name: 'strings', description: 'inputs')[:row_count]).to eq(1)
  end

  it 'reports invalid native structured output without a second call or a new dataset' do
    expect(Legion::LLM).to receive(:structured).once.and_return({ valid: false, data: nil, error: 'invalid JSON' })
    expect(client.generate_dataset(name: 'invalid', description: 'inputs')[:error]).to include('valid JSON')
    expect(client.get_dataset(name: 'invalid')).to eq(error: 'not_found')
  end

  it 'rejects a structured object instead of fabricating an array' do
    allow(Legion::LLM).to receive(:structured).and_return({ valid: true, data: { input: 'x' } })
    expect(client.generate_dataset(name: 'object', description: 'inputs')[:error]).to include('valid JSON')
  end

  it 'rejects rows that fail the native dataset shape' do
    allow(Legion::LLM).to receive(:structured).and_return({ valid: true, data: [{ expected_output: 'missing input' }] })
    expect(client.generate_dataset(name: 'missing-input', description: 'inputs')[:error]).to include('valid JSON')
  end

  it 'reports a stopped optional LLM without dispatching' do
    allow(Legion::LLM).to receive(:started?).and_return(false)
    expect(Legion::LLM).not_to receive(:structured)
    expect(client.generate_dataset(name: 'stopped', description: 'inputs')).to eq(error: 'legion-llm is not available')
  end

  it 'reports an unloaded optional LLM helper without dispatching' do
    hide_const('Legion::LLM::Helper')
    expect(Legion::LLM).not_to receive(:structured)
    expect(client.generate_dataset(name: 'unloaded', description: 'inputs')).to eq(error: 'legion-llm is not available')
  end

  it 'propagates unexpected inference errors instead of claiming generation succeeded' do
    allow(Legion::LLM).to receive(:structured).and_raise(ArgumentError, 'invalid request')
    expect { client.generate_dataset(name: 'failed', description: 'inputs') }.to raise_error(ArgumentError, 'invalid request')
    expect(client.get_dataset(name: 'failed')).to eq(error: 'not_found')
  end
end
