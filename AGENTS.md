# AGENTS.md

## Agent skills

### Issue tracker

Issues and specs live as GitHub issues in `TomGrozev/arangox_ecto`. See `docs/agents/issue-tracker.md`.

### Triage labels

Five canonical labels, one string per role. See `docs/agents/triage-labels.md`.

### Domain docs

Single-context: `GLOSSARY.md` at the root, ADRs in `docs/adr/`. See `docs/agents/domain.md`.

## Stack

elixir (stack pack: rule://stack-elixir)

## Checks

Run `mix precommit` before committing. It runs `mix format --check-formatted`, `mix compile --warnings-as-errors`, `mix credo`, and `mix doctor --summary`. The same command runs in the git pre-commit hook and in CI.

`mix test` needs a reachable ArangoDB and does not run in the hook. Start one, then run it with `DB_ENDPOINT=http://localhost:8529 DB_USER=root DB_PASSWORD=CI-PIPELINE mix test`.
