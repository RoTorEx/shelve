#!/usr/bin/env sh
set -eu

binary="${1:?binary path is required}"
install_dir="${2:?install directory is required}"
[ -x "$binary" ] || { echo "ERROR: missing binary $binary" >&2; exit 1; }
stage="$(mktemp -d "${TMPDIR:-/tmp}/shelve-local.XXXXXX")"
trap 'rm -rf "$stage"' EXIT HUP INT TERM
cp "$binary" "$stage/shelve"
cp config.example.toml "$stage/config.example.toml"
tar -czf "$stage/shelve.tar.gz" -C "$stage" shelve config.example.toml
sh scripts/install.sh --archive "$stage/shelve.tar.gz" --dir "$install_dir"
