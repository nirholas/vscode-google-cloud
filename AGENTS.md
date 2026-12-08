# AGENTS.md

Operating notes for AI coding agents (Claude Code, Codex, Cursor, Copilot and others) working in this repository. Everything here is derived from the files actually in the tree, so trust it over guesses, and update it when the facts change.

## What this repository is

Run unlimited VS Code instances in your browser using Google Cloud. One script, full dev environment, no Codespaces limits.

- Source: https://github.com/nirholas/vscode-google-cloud
- Primary language: Shell
- License: Other (see the LICENSE file)

## Repository layout

- `gcp-vscode.sh`: the whole tool. Subcommands call `gcloud compute`; every gcloud call goes through the `gcloud()` wrapper so `--dry-run` can print instead of run.
- `tests/gcp-vscode.test.sh`: behaviour tests that run the real script against a recording `gcloud` stub on PATH.
- `examples/dry-run-tour.sh`: runnable walkthrough of every command in dry-run mode.
- `plugins/gcp-code-server/`: Claude Code skill that drives the script.
- `.env.example`, `README.md`, `llms.txt`, `llms-full.txt`, `LICENSE`

## Setup

There is no package manifest. The only requirements are bash and the gcloud CLI (`./gcp-vscode.sh setup` installs gcloud). Tests and the dry-run example need neither.

## Commands

- Test: `./tests/gcp-vscode.test.sh` (or `make test`). No cloud account or credentials needed.
- Lint: `make lint` (shellcheck over the script, test and example).
- Preview any command safely: `GCP_PROJECT_ID=demo-project ./gcp-vscode.sh --dry-run create my-vm`.
- Never run `create`, `resize`, `delete` or `setup` against a real project to "try" a change: they bill the project. Use `--dry-run` or the stub-based tests.
- `llms-full.txt` is the README inlined without badges and the growth footer; regenerate it when the README changes.

## Conventions

- `.env` files are gitignored; never commit credentials, and read configuration from environment variables.
- Commit messages follow Conventional Commits (`type(scope): summary`), matching the existing history.
- Read the surrounding code before adding to it, and match its naming, file organisation and error-handling style.
- Keep `README.md` accurate: if a change alters behaviour, commands or configuration, update the docs in the same commit.
- Do not leave TODO comments, stub functions, placeholder data or commented-out code behind. Finish what you start or leave it out.
- Small, focused commits with a subject line that describes the change, not the act of committing.

## Where to raise things

- Bugs and feature requests: https://github.com/nirholas/vscode-google-cloud/issues
- Questions and ideas: https://github.com/nirholas/vscode-google-cloud/discussions
- Security issues: report privately at https://github.com/nirholas/vscode-google-cloud/security/advisories/new, never in a public issue.
