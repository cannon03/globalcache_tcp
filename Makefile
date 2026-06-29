.PHONY: analyze test format check ci

analyze:
	dart analyze

test:
	dart test

format:
	dart format .

check:
	dart format --set-exit-if-changed .
	dart analyze
	dart test

ci: check
