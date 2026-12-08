#!/usr/bin/env bash
set -euo pipefail

REPO_DIR="$(cd "$(dirname "$(readlink -f "$0")")" && pwd)"
CONFIG_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/opencode"
STAMP="$(date +%Y%m%d%H%M%S)"
ASSUME_YES=false

for arg in "$@"; do
    case "$arg" in
        -y|--yes)
            ASSUME_YES=true
            ;;
        -h|--help)
            echo "Usage: $0 [-y|--yes]"
            exit 0
            ;;
        *)
            echo "Unknown option: $arg" >&2
            exit 1
            ;;
    esac
done

mkdir -p "$CONFIG_DIR"

link_path() {
    local target="$1" link="$2"
    if [ -L "$link" ]; then
        rm -f "$link"
    elif [ -e "$link" ]; then
        echo "WARN: $link exists and is not a symlink; leaving it unchanged"
        return 0
    fi
    ln -s "$target" "$link"
    echo "linked $link -> $target"
}

link_path "$REPO_DIR/.agents/skills" "$CONFIG_DIR/skills"
link_path "$REPO_DIR/opencode/commands" "$CONFIG_DIR/commands"

# OpenCode v2 no longer reads the v1 config.json / tui.json files.
for legacy in config.json tui.json; do
    if [ -f "$CONFIG_DIR/$legacy" ]; then
        echo "WARN: $CONFIG_DIR/$legacy is an OpenCode v1 file and is ignored by v2."
        echo "      Move its settings into opencode.json (server) or cli.json (TUI), then delete it."
    fi
done

deploy_file() {
    local src="$1" dst="$2" label="$3" reply=""
    if [ ! -f "$src" ]; then
        echo "ERROR: template not found: $src" >&2
        return 1
    fi
    if [ -f "$dst" ] && cmp -s "$src" "$dst"; then
        echo "$label: already up to date"
        return 0
    fi
    if [ -f "$dst" ]; then
        cp "$dst" "$dst.$STAMP.bak"
        echo "$label: backup -> $dst.$STAMP.bak"
        echo "$label: diff (current -> template)"
        diff -u "$dst" "$src" || true
        if [ "$ASSUME_YES" != true ]; then
            read -r -p "Overwrite $dst? (y/N) " reply || true
            if [[ ! "$reply" =~ ^[Yy]$ ]]; then
                echo "$label: kept existing file"
                return 0
            fi
        fi
    fi
    cp "$src" "$dst"
    echo "$label: deployed -> $dst"
}

deploy_file "$REPO_DIR/AGENTS.global.md" "$CONFIG_DIR/AGENTS.md" "AGENTS.md"
deploy_file "$REPO_DIR/config.global.json" "$CONFIG_DIR/opencode.json" "opencode.json"
deploy_file "$REPO_DIR/cli.global.json" "$CONFIG_DIR/cli.json" "cli.json"

# wiki-mcp URL is a token-bearing address and is read from a secret file.
WIKI_SECRET="${HOME}/.secrets/wiki-mcp-url"
if [ ! -f "$WIKI_SECRET" ]; then
    echo "WARN: $WIKI_SECRET is missing; wiki-mcp will not connect."
    echo "      Create it with the wiki MCP URL and chmod 600."
fi

echo
echo "Done. Verify with:"
echo "  opencode debug config"
echo "  opencode mcp list"
