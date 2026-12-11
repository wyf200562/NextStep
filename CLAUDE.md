# NextStep

## Agent skills

### Build, test, run

The `ios-build` skill owns the loop; every command in it goes through `scripts/ios`, which pins
the scheme, `build/DD` and the one simulator. Reference — the `xcode` MCP surface, the device
rule, the recovery steps — is `docs/agents/build.md`.

### Issue tracker

Issues and specs live as GitHub issues in `wyf200562/NextStep`, driven with the `gh` CLI. See `docs/agents/issue-tracker.md`.

### Triage labels

The five canonical triage roles use their default label names, applied as GitHub issue labels. See `docs/agents/triage-labels.md`.

### Domain docs

Single-context layout: one `GLOSSARY.md` and `docs/adr/` at the repo root. See `docs/agents/domain.md`.

### Standards

Judgement rules live in `CODING_STANDARDS.md`, applied at review. Mechanical rules fail a build in `NextStepTests/Conventions/` — add new mechanical checks there. Write the answer into the code — name, type, constant, assertion, test; what the code cannot say goes into `docs/adr/` or `docs/design/` — Swift sources are comment-free.
