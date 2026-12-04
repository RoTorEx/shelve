#!/usr/bin/env sh
set -eu

repo="${SHELVE_INSTALL_REPO:-RoTorEx/shelve}"
version="${SHELVE_VERSION:-latest}"
install_dir="${SHELVE_INSTALL_DIR:-$HOME/.shelve}"
config_dir="${SHELVE_CONFIG_DIR:-}"
archive_path=""
update_path=1

usage() {
    cat <<'EOF'
Usage: shelve-install.sh [--version VERSION|latest] [--dir PATH] [--config-dir PATH] [--archive PATH] [--no-path-update]

Installs a macOS GitHub Release. Existing configuration is preserved.
EOF
}

while [ "$#" -gt 0 ]; do
    case "$1" in
        --version) version="${2:?missing version}"; shift 2 ;;
        --dir|--install-dir) install_dir="${2:?missing install directory}"; shift 2 ;;
        --config-dir) config_dir="${2:?missing config directory}"; shift 2 ;;
        --archive) archive_path="${2:?missing archive path}"; shift 2 ;;
        --no-path-update) update_path=0; shift ;;
        -h|--help) usage; exit 0 ;;
        *) echo "ERROR: unknown option: $1" >&2; usage >&2; exit 1 ;;
    esac
done

if [ -z "$config_dir" ]; then
    config_dir="$install_dir"
    if [ -n "${XDG_CONFIG_HOME:-}" ]; then
        config_dir="$XDG_CONFIG_HOME/shelve"
    fi
fi

[ "$(uname -s)" = "Darwin" ] || { echo "ERROR: shelve releases currently support macOS only" >&2; exit 1; }
case "$(uname -m)" in
    arm64|aarch64) arch=aarch64 ;;
    x86_64|amd64) arch=x86_64 ;;
    *) echo "ERROR: unsupported architecture: $(uname -m)" >&2; exit 1 ;;
esac

archive="shelve-macos-$arch.tar.gz"
temp_dir="$(mktemp -d "${TMPDIR:-/tmp}/shelve-install.XXXXXX")"
temporary=
trap 'rm -rf "$temp_dir"; if [ -n "$temporary" ]; then rm -f "$temporary"; fi' EXIT HUP INT TERM
token="${GH_INSTALLER_TOKEN:-${GH_TOKEN:-${GITHUB_TOKEN:-}}}"

github_curl() {
    if [ -n "$token" ]; then
        printf 'header = "Authorization: Bearer %s"\n' "$token" |
            curl --config - -fsSL "$@"
    else
        curl -fsSL "$@"
    fi
}

if [ -n "$archive_path" ]; then
    cp "$archive_path" "$temp_dir/$archive"
    if [ -f "$archive_path.sha256" ]; then
        cp "$archive_path.sha256" "$temp_dir/$archive.sha256"
    fi
else
    if [ "$version" = latest ]; then
        latest="$(github_curl --output /dev/null --write-out '%{url_effective}' "https://github.com/$repo/releases/latest")"
        prefix="https://github.com/$repo/releases/tag/v"
        version="${latest#"$prefix"}"
        printf '%s\n' "$version" | grep -Eq '^(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)$' ||
            { echo "ERROR: could not resolve the stable release" >&2; exit 1; }
    else
        version="${version#v}"
    fi
    printf '%s\n' "$version" | grep -Eq '^(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)\.(0|[1-9][0-9]*)(-(alpha|beta|rc)\.(0|[1-9][0-9]*))?$' ||
        { echo "ERROR: invalid version" >&2; exit 1; }
    base="https://github.com/$repo/releases/download/v$version"
    github_curl --output "$temp_dir/$archive" "$base/$archive"
    github_curl --output "$temp_dir/$archive.sha256" "$base/$archive.sha256"
fi
if [ -f "$temp_dir/$archive.sha256" ]; then
    expected="$(awk 'NR == 1 { print $1 }' "$temp_dir/$archive.sha256")"
    actual="$(shasum -a 256 "$temp_dir/$archive" | awk '{ print $1 }')"
    [ "$actual" = "$expected" ] || { echo "ERROR: archive checksum mismatch" >&2; exit 1; }
fi

tar -xzf "$temp_dir/$archive" -C "$temp_dir" shelve config.example.toml
[ -f "$temp_dir/shelve" ] && [ ! -L "$temp_dir/shelve" ] && [ -x "$temp_dir/shelve" ] ||
    { echo "ERROR: archive does not contain a regular executable shelve" >&2; exit 1; }
[ -f "$temp_dir/config.example.toml" ] && [ ! -L "$temp_dir/config.example.toml" ] ||
    { echo "ERROR: archive does not contain a regular config.example.toml" >&2; exit 1; }
version_output="$(SHELVE_CONFIG="$temp_dir/probe/config.toml" "$temp_dir/shelve" -V)"
case "$version_output" in
    'shelve '?*) ;;
    *) echo "ERROR: invalid shelve version output" >&2; exit 1 ;;
esac
if [ "$version" != latest ] && [ "$version_output" != "shelve ${version#v}" ]; then
    echo "ERROR: archive does not contain shelve ${version#v}" >&2
    exit 1
fi

umask 077
mkdir -p "$install_dir/bin" "$config_dir"
temporary="$(mktemp "$install_dir/bin/.shelve-install.XXXXXX")"
cp "$temp_dir/shelve" "$temporary"
chmod 0755 "$temporary"
config="$config_dir/config.toml"
if [ ! -e "$config" ] && [ ! -L "$config" ]; then
    (set -C; cat "$temp_dir/config.example.toml" > "$config") || [ -f "$config" ]
fi
[ -f "$config" ] || { echo "ERROR: expected configuration file $config" >&2; exit 1; }
marker="$install_dir/.shelve-install"
[ ! -L "$marker" ] || { echo "ERROR: expected a regular marker at $marker" >&2; exit 1; }
if [ ! -e "$marker" ]; then
    (set -C; : > "$marker") || [ -f "$marker" ]
fi
[ -f "$marker" ] || { echo "ERROR: expected a regular marker at $marker" >&2; exit 1; }
[ ! -d "$install_dir/bin/shelve" ] || { echo "ERROR: executable path is a directory" >&2; exit 1; }

if [ "$update_path" -eq 1 ]; then
    case "${SHELL:-}" in */bash) profile="$HOME/.bashrc" ;; *) profile="$HOME/.zshrc" ;; esac
    if [ "$install_dir" = "$HOME/.toolbelt/shelve" ]; then
        line='export PATH="$HOME/.toolbelt/shelve/bin:$PATH"'
    elif [ "$install_dir" = "$HOME/.shelve" ]; then
        line='export PATH="$HOME/.shelve/bin:$PATH"'
    else
        quoted="$(printf '%s' "$install_dir/bin" | sed "s/'/'\\\\''/g")"
        line="export PATH='$quoted':\$PATH"
    fi
    touch "$profile"
    grep -Fqx "$line" "$profile" || printf '\n# x-cli-shelve\n%s\n' "$line" >> "$profile"
fi

mv -f "$temporary" "$install_dir/bin/shelve"
temporary=
echo "Installed $install_dir/bin/shelve"
echo "Configuration: $config"
echo "Run: export PATH=\"$install_dir/bin:\$PATH\""
