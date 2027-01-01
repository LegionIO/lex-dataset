# Changelog

## [0.2.8] - 2026-12-31

### Changed
- Require owned model files normally and bind each actual named model through the native Data API, including the optional trace model.
- Require `legion-data` 1.11.26 for its native per-model binding primitive.
- Resolve the released Data dependency normally in development and CI.

## [0.2.7] - 2026-12-31

### Changed
- Move shared dataset and experiment persistence into native named Data models and the extension's five-table migration.
- Require explicit Data owner initialization; retain legacy `db:` only for the exact active store.
- Preserve optional externally populated trace sampling through a named read-only model, with explicit unavailable-source results.
- Keep dataset operations local, move implementation helpers outside runner discovery, and add metadata-only operation logging.
- Use the native optional LLM helper and validated structured rows while preserving schema guidance, caller identity and model selection.

### Fixed
- Build the development SQLite extension for the selected Ruby instead of loading an incompatible prebuilt preview ABI.
- Return lookup errors when exporting a missing dataset instead of writing an empty successful export.
- Reject non-array JSON imports instead of silently importing an empty dataset.

## [0.2.6] - 2026-03-30

### Changed
- Refine local dispatch behavior by adding a module-level `remote_invocable?` helper alongside `extend self`

## [0.2.5] - 2026-03-30

### Changed
- update to rubocop-legion 0.1.7, resolve all offenses

## [0.2.4] - 2026-03-26

### Changed
- set remote_invocable? false for local dispatch

## [0.2.3] - 2026-03-24

### Changed
- Add `caller:` identity parameter to `Legion::LLM.structured` and `Legion::LLM.chat` call sites in `invoke_llm`, identifying the caller as `{ extension: 'lex-dataset', operation: 'generate' }`

## [0.2.2] - 2026-03-22

### Changed
- Add legion-cache, legion-crypt, legion-data, legion-json, legion-logging, legion-settings, legion-transport as runtime dependencies
- Update spec_helper with real sub-gem helper stubs replacing manual Legion::Logging mock

## [0.2.1] - 2026-03-19

### Added
- `Runners::Dataset#generate_dataset`: uses `legion-llm` to generate test case rows from a natural language description
- Supports `count:`, `schema:`, and `model:` kwargs; uses `Legion::LLM.structured` when available, falls back to `Legion::LLM.chat`
- JSON retry logic: retries once with correction prompt if LLM returns invalid JSON; returns error hash after second failure
- 15 specs covering all paths (structured, chat fallback, retry, error handling)

## [0.2.0] - 2026-03-20

### Added
- `Runners::Sampling`: create datasets from OTel trace spans
- 4 sampling strategies: recent, random, error_biased, stratified
- Filters: span_kind, status, time_range

## [0.1.0] - 2026-03-17

### Added
- `Helpers::ImportExport`: CSV, JSON, JSONL import and export
- `Runners::Dataset`: create, import, export, list, get with immutable versioning
- `Runners::Experiment`: run_experiment with evaluator integration, compare with regression detection
- Standalone `Client` class
- SQLite-backed storage with 5 tables (datasets, dataset_versions, dataset_rows, experiments, experiment_results)
