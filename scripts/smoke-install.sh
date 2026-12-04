#!/usr/bin/env sh
set -eu

target="${1:?target is required}"
version="${2:?version is required}"
output_dir="${3:?output directory is required}"

case "$target" in
    aarch64-apple-darwin) arch=aarch64 ;;
    x86_64-apple-darwin) arch=x86_64 ;;
    *) echo "ERROR: unsupported release target: $target" >&2; exit 1 ;;
esac

temp_dir="$(mktemp -d "${TMPDIR:-/tmp}/shelve-smoke.XXXXXX")"
trap 'rm -rf "$temp_dir"' EXIT HUP INT TERM
archive="$output_dir/shelve-macos-$arch.tar.gz"
checksum="$archive.sha256"
expected="$(awk 'NR == 1 { print $1 }' "$checksum")"
actual="$(shasum -a 256 "$archive" | awk '{ print $1 }')"
[ "$actual" = "$expected" ] || { echo "ERROR: packaged archive checksum mismatch" >&2; exit 1; }

SHELVE_INSTALL_DIR="$temp_dir/unselected" sh scripts/install.sh \
    --archive "$archive" \
    --dir "$temp_dir/custom install" \
    --config-dir "$temp_dir/config" \
    --no-path-update

binary="$temp_dir/custom install/bin/shelve"
actual="$(SHELVE_CONFIG="$temp_dir/probe/config.toml" "$binary" -V)"
[ "$actual" = "shelve $version" ] || { echo "ERROR: expected shelve $version, got $actual" >&2; exit 1; }
[ "$(SHELVE_CONFIG="$temp_dir/probe/config.toml" "$binary" --version)" = "$actual" ]
[ -f "$temp_dir/custom install/.shelve-install" ] && [ ! -e "$temp_dir/unselected" ]
[ -f "$temp_dir/config/config.toml" ] || { echo "ERROR: installer did not create config" >&2; exit 1; }

printf '# preserve-existing-config\n' > "$temp_dir/config/config.toml"
sh scripts/install.sh \
    --archive "$archive" \
    --install-dir "$temp_dir/custom install" \
    --config-dir "$temp_dir/config" \
    --no-path-update >/dev/null
grep -Fqx '# preserve-existing-config' "$temp_dir/config/config.toml" || {
    echo "ERROR: installer replaced existing config" >&2
    exit 1
}
mkdir "$temp_dir/public"
HOME="$temp_dir/public" XDG_CONFIG_HOME= SHELVE_INSTALL_DIR= SHELVE_CONFIG_DIR= \
    sh scripts/install.sh --archive "$archive" --no-path-update >/dev/null
test -f "$temp_dir/public/.shelve/.shelve-install"
test -f "$temp_dir/public/.shelve/config.toml"
test "$(HOME="$temp_dir/public" "$temp_dir/public/.shelve/bin/shelve" --version)" = "$actual"
echo "Smoke install passed: $actual"
