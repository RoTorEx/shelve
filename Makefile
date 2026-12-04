.PHONY: install-local build test lint fmt check run package-release smoke-install release release-push

BIN_NAME := shelve
CONSTRUCTION_SIDE ?= $(HOME)/construction_side
CARGO_TARGET_DIR ?= $(CONSTRUCTION_SIDE)/shelve/target
INSTALL_DIR ?= $(or $(SHELVE_INSTALL_DIR),$(HOME)/.shelve)
DIST_DIR ?= $(CONSTRUCTION_SIDE)/shelve/dist
TARGET ?= $(shell rustc -vV | sed -n 's/^host: //p')
VERSION := $(shell sed -n 's/^version = "\(.*\)"/\1/p' Cargo.toml | head -n 1)
export CARGO_TARGET_DIR

build:
	cargo build --release --locked

test:
	cargo test --locked

lint:
	cargo clippy --locked --all-targets -- -D warnings

fmt:
	cargo fmt --all

check:
	cargo fmt --all -- --check
	cargo check --locked --all-targets
	cargo clippy --locked --all-targets -- -D warnings
	cargo test --locked --all-targets
	cargo build --release --locked
	sh -n scripts/*.sh
	sh scripts/install.sh --help >/dev/null

run:
	cargo run --locked --

install-local: build
	sh scripts/install-local.sh "$(CARGO_TARGET_DIR)/release/$(BIN_NAME)" "$(INSTALL_DIR)"

package-release: build
	sh scripts/package-release.sh "$(TARGET)" "$(VERSION)" "$(DIST_DIR)"

smoke-install:
	sh scripts/smoke-install.sh "$(TARGET)" "$(VERSION)" "$(DIST_DIR)"

release:
	sh scripts/release.sh

release-push:
	@set -eu; \
	test "$$(git branch --show-current)" = main || { echo "Release push requires main" >&2; exit 1; }; \
	test -z "$$(git status --porcelain)" || { echo "Release push requires a clean checkout" >&2; exit 1; }; \
	version="$$(sed -n 's/^version = "\(.*\)"/\1/p' Cargo.toml | head -n 1)"; \
	tag="refs/tags/v$$version"; \
	test "$$(git cat-file -t "$$tag")" = tag || { echo "Expected annotated $$tag" >&2; exit 1; }; \
	test "$$(git rev-parse "$$tag^{commit}")" = "$$(git rev-parse HEAD)" || { echo "$$tag must identify HEAD" >&2; exit 1; }; \
	git push --no-follow-tags origin refs/heads/main:refs/heads/main; \
	git push --no-follow-tags origin "$$tag:$$tag"
