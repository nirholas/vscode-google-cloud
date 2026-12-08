.PHONY: test lint tour

test:
	./tests/gcp-vscode.test.sh

lint:
	@command -v shellcheck >/dev/null || { echo "shellcheck is not installed: https://www.shellcheck.net"; exit 1; }
	shellcheck gcp-vscode.sh tests/gcp-vscode.test.sh examples/dry-run-tour.sh

tour:
	./examples/dry-run-tour.sh
