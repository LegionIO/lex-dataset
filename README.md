# lex-dataset

Named datasets, stored rows, file import/export and evaluator experiments for LegionIO.

## Installation and storage

```ruby
gem 'lex-dataset'
```

Requires Ruby 3.4+ and `legion-data` 1.11.26+. Dataset and experiment records use the configured **shared Data store**. The application owns Data setup and shutdown; requiring this gem or constructing a client never opens a database, migrates tables or rebinds models.

During explicitly selected extension deployment, the normal framework data build runs `Legion::Extensions::Dataset::Data.build`. Its native migration owns `datasets`, `dataset_versions`, `dataset_rows`, `experiments` and `experiment_results`. Existing compatible tables and row IDs are retained. An incompatible existing schema fails with reconciliation guidance. The migration has no destructive rollback.

A process using an already provisioned schema loads the actual named models through the Data SDK:

```ruby
require 'legion/data'
require 'legion/extensions/dataset'

# After the application's ordinary configured Data setup:
require 'legion/extensions/dataset/data/models/dataset'
require 'legion/extensions/dataset/data/models/dataset_version'
require 'legion/extensions/dataset/data/models/dataset_row'
require 'legion/extensions/dataset/data/models/experiment'
require 'legion/extensions/dataset/data/models/experiment_result'
[
  Legion::Extensions::Dataset::Data::Model::Dataset,
  Legion::Extensions::Dataset::Data::Model::DatasetVersion,
  Legion::Extensions::Dataset::Data::Model::DatasetRow,
  Legion::Extensions::Dataset::Data::Model::Experiment,
  Legion::Extensions::Dataset::Data::Model::ExperimentResult
].each { |model| Legion::Data::Models.bind_model(model: model) }
client = Legion::Extensions::Dataset::Client.new
```

Legacy `Client.new(db: active_database)` accepts only the exact already active named-model store. A different handle, including another handle to the same file, raises `ArgumentError`. The argument is a construction-time compatibility check only; clients retain no connection and each operation follows the active named Data owner. Applications own normal setup, model loading/rebinding and shutdown. Missing deployment/schema remains an error instead of creating an empty replacement database.

## Datasets and files

```ruby
client.create_dataset(
  name: 'qa-pairs-v1',
  description: 'Question-answer evaluation set',
  rows: [{ input: 'What is BGP?', expected_output: 'Border Gateway Protocol' }]
)
# => { created: true, name: 'qa-pairs-v1', version: 1, row_count: 1 }

client.get_dataset(name: 'qa-pairs-v1')
client.get_dataset(name: 'qa-pairs-v1', version: 1)
client.list_datasets # retains its Array<Hash> contract

client.import_dataset(name: 'qa-from-file', path: '/data/qa.jsonl', format: 'jsonl')
client.export_dataset(name: 'qa-pairs-v1', path: '/tmp/export.json', format: 'json')
```

A create registers a unique dataset name and its first version with ordinary individual native writes. A failed write propagates its real error and can leave earlier writes in place; Dataset adds no transaction, lock or automatic recovery protocol. Duplicate names retain their uniqueness error. The model records a content hash, but this release has no public append-version or deduplication operation. Existing historical versions can be selected with `version:`. Missing datasets or versions return `error: 'not_found'` or `error: 'version_not_found'`; export forwards that error without writing a file.

| Format | Shape |
|---|---|
| `json` | Array of row objects (default); a non-array raises `ArgumentError` |
| `jsonl` | One JSON row object per line |
| `csv` | Headers: `input`, `expected_output`, `metadata` |

## Experiments and trace sampling

```ruby
client.run_experiment(
  name: 'uppercase', dataset_name: 'qa-pairs-v1',
  task_callable: ->(input) { input.upcase }, evaluators: []
)
client.compare_experiments(exp1_name: 'baseline', exp2_name: 'candidate')
client.sample_from_traces(dataset_name: 'recent-traces', sample_size: 20, strategy: :recent)
```

Evaluators implement `evaluate(input:, output:, expected:)`; existing optional evaluator names are recorded in the experiment configuration. Strategies are `recent`, `random`, `error_biased` and `stratified`; filters are `span_kind`, `status` and `time_range` in seconds.

The optional `traces` relation belongs to the application's existing trace producer. Dataset never creates or changes it. Sampling requires its supported `span_kind` and `input` string columns, `status` string column and `created_at` datetime column in the active shared store. Normal explicit extension data build loads the read-only Trace model only when that relation is compatible. For a provisioned process loading models separately, require `legion/extensions/dataset/data/optional_models/trace` and pass the actual `Legion::Extensions::Dataset::Data::Model::Trace` class to `Legion::Data::Models.bind_model(model:)` after the source is provisioned and validated. An absent, incompatible or unloaded trace source returns `error: 'trace_source_unavailable'`.

The extension retains its local-only subscription policy and generates no fleet subscriptions. Existing HTTP/tool discovery and exposure remain governed by the host's native configuration; no operations or permissions are added. Experiment callables and file paths retain their existing caller-local semantics.

## Optional dataset generation

Load and configure the application's optional published `legion-llm` integration before calling:

```ruby
client.generate_dataset(name: 'generated', description: 'Short greeting pairs', count: 10,
                        schema: { input: 'greeting', expected_output: 'uppercase greeting' }, model: 'example-model')
```

The native LLM helper receives the selected model, row-output schema and caller identity. `schema:` remains guidance in the generation prompt. Only a valid structured array of input/output rows is persisted. Native LLM retry and routing controls remain responsible for inference; Dataset sends no alternate request after an invalid result. An unavailable optional integration returns `error: 'legion-llm is not available'`.

## Development

The development SQLite dependency builds its native extension for the selected Ruby, avoiding incompatible prebuilt preview binaries. The guarded development dependency uses the normal sibling Data checkout when present. Published dependency qualification and CI still require the stated released Data version.

```bash
bundle install
mkdir -p tmp
bundle exec rspec --format json --out tmp/rspec_results.json --format progress --out tmp/rspec_progress.txt
bundle exec rubocop -A
```

The suite uses disposable native SQLite Data stores and stubs the published inference boundary; it makes no model, broker or production database calls.

## Lint rule limitations

Seven exact declaration lines retain documented false-positive relief; the rules remain enabled on every other line. The existing [migration reminder issue](https://github.com/LegionIO/rubocop-legion/issues/6) applies to `dataset.rb`: it reports literal `data_required? = true` even though the actual native migration exists.

The current [EagerSequelModel rule](https://github.com/LegionIO/rubocop-legion/blob/main/lib/rubocop/cop/legion/framework/eager_sequel_model.rb) only examines superclass syntax and cannot observe native post-migration registration. Its six exact affected declarations are:

| Rule | Source |
|---|---|
| DataRequiredWithoutMigrations | `lib/legion/extensions/dataset.rb` |
| EagerSequelModel | `lib/legion/extensions/dataset/data/models/dataset.rb` |
| EagerSequelModel | `lib/legion/extensions/dataset/data/models/dataset_row.rb` |
| EagerSequelModel | `lib/legion/extensions/dataset/data/models/dataset_version.rb` |
| EagerSequelModel | `lib/legion/extensions/dataset/data/models/experiment.rb` |
| EagerSequelModel | `lib/legion/extensions/dataset/data/models/experiment_result.rb` |
| EagerSequelModel | `lib/legion/extensions/dataset/data/optional_models/trace.rb` |

The full native suite requires the root entrypoint before Data setup, so prematurely requiring these models fails cold bootstrap. It then exercises actual owner migration, schema compatibility, constructor non-effects and model rebinding after reconnect. Optional Trace loads only after its external relation is present and compatible. No anonymous factory, superclass syntax workaround, directory exemption or global disabled cop replaces these behavior checks. `Style/ModuleFunction` remains enabled with `EnforcedStyle: extend_self` to enforce the framework's public runner convention.

MIT
