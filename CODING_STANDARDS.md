# Coding Standards

Repo-specific rules for `arangox_ecto`. Rules true of any Elixir repo live in the stack pack. These are one-line rules; a rule that a check can enforce belongs in `## Checks` of `AGENTS.md` instead.

## Naming and layout

- Name predicates `thing?/1` without an `is_` prefix; reserve `is_*` for guard-safe `defguard`s (`lib/arangox_ecto.ex:1334`, `lib/arangox_ecto/geodata.ex:12`).
- Keep ArangoDB wire option names in camelCase inside structs and option lists (`includeAllFields`, `trackListPositions`); use snake_case for Elixir function names (`lib/arangox_ecto/view/link.ex:24`, `lib/arangox_ecto/migration.ex:776`).
- Put Ecto behaviours in `lib/arangox_ecto/behaviour/`, migration objects in `lib/arangox_ecto/migration/`, and mix tasks in `lib/mix/tasks/arango.*.ex` with shared helpers in `Mix.ArangoXEcto` (`lib/arangox_ecto/adapter.ex:126`, `lib/mix/tasks/arango.migrate.ex:1`).

## Public API and errors

- Give every public database function a `repo` clause and an adapter-meta clause; the repo clause resolves meta with `Ecto.Adapter.lookup_meta/1` (`lib/arangox_ecto.ex:444`, `lib/arangox_ecto.ex:618`).
- Represent migration actions as `{action, object, subcommands}` tuples; add a `reverse/1` clause for every command that must work under `change/0`, and add each new bare-call DSL name to `.formatter.exs` (`lib/arangox_ecto/migration/runner.ex:315`, `.formatter.exs:1`).
- Return `{:error, reason}` for remote database failures and raise for programmer error: `ArgumentError` for invalid arguments, `Ecto.MigrationError` for invalid migration state, `Mix.raise` for task failures (`lib/arangox_ecto.ex:752`, `lib/arangox_ecto/migration/runner.ex:91`, `lib/mix/arangox_ecto.ex:31`).

## Data access and config

- Run all AQL through `ArangoXEcto.aql_query/4` or `aql_query!/4`, never through `Arangox.cursor` directly, so transactions, prefix selection, logging and telemetry apply (`lib/arangox_ecto/behaviour/queryable.ex:135`).
- Route every schema change through `execute_ddl/3` or `ArangoXEcto.Migrator.execute_command/3`, including dynamic-mode auto-creation (`lib/arangox_ecto/adapter.ex:255`, `lib/arangox_ecto.ex:789`).
- Derive collection names from `__schema__(:source)`; never downcase a module name (`lib/arangox_ecto/behaviour/schema.ex:24`).
- Resolve the target database from `:prefix` with `Adapter.get_database/2` and build REST paths with `ArangoXEcto.__build_connection_url__/4` (`lib/arangox_ecto/adapter.ex:329`).
- Never hardcode the migrations collection or repo; resolve them with `SchemaMigration.get_repo_and_source/2`, which honors `:migration_source` and `:migration_repo` (`lib/arangox_ecto/migration/schema_migration.ex:53`).
- Read `:static` from the repo config at the call site with a `true` default, and raise in static mode for dynamic-only operations (`lib/arangox_ecto.ex:756`, `lib/arangox_ecto/behaviour/schema.ex:46`).

## Tests and logging

- Mirror `lib/` paths for unit tests; put database tests in `test/integration` and use `ArangoXEcto.Integration.Case`, declaring collections in `write:`/`read:` options instead of manual checkout calls (`test/integration/repo_test.exs:2`, `test/arangox_ecto/types/geojson_test.exs:1`).
- Add a test tag only when `ExUnit.start(exclude: ...)` or a filter consumes it (`test/test_helper.exs:105`).
- Log query paths through `Adapter.with_log/3`, not `Logger` directly, so log options, AQL colouring and telemetry metadata stay consistent (`lib/arangox_ecto/adapter.ex:372`, `lib/arangox_ecto.ex:456`).
