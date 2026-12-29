#!/usr/bin/env bash
# Installs the tool versions pinned in rokit.toml (Rojo, StyLua, Selene) into .tools/bin.
# Uses the GitHub CLI, so it needs GH_TOKEN in CI. Works on Linux (CI) and Windows (Git Bash).
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
dest="${TOOLS_DIR:-$root/.tools/bin}"
mkdir -p "$dest"

case "$(uname -s)" in
	Linux*) os=linux ;;
	MINGW* | MSYS* | CYGWIN*) os=windows ;;
	Darwin*) os=macos ;;
	*) echo "install-tools: unsupported OS $(uname -s)" >&2; exit 1 ;;
esac

# version pinned for a tool in rokit.toml, e.g. pin rojo -> 7.8.1
pin() {
	local v
	v="$(grep -iE "^$1[[:space:]]*=" "$root/rokit.toml" | sed -E 's/.*@([^"]+)".*/\1/')"
	if [ -z "$v" ]; then
		echo "install-tools: no version for '$1' in rokit.toml" >&2
		exit 1
	fi
	echo "$v"
}

# fetch <repo> <tag> <asset glob> <binary name>
fetch() {
	local repo="$1" tag="$2" pattern="$3" bin="$4"
	local exe="$bin"
	[ "$os" = windows ] && exe="$bin.exe"
	if [ -x "$dest/$exe" ]; then
		echo "install-tools: $exe already present"
		return
	fi
	local tmp
	tmp="$(mktemp -d)"
	local attempt
	for attempt in 1 2 3 4 5; do
		if gh release download "$tag" --repo "$repo" --pattern "$pattern" --dir "$tmp" --clobber; then
			break
		fi
		echo "install-tools: download of $repo $tag failed (attempt $attempt), retrying" >&2
		sleep $((attempt * 3))
		[ "$attempt" = 5 ] && { echo "install-tools: giving up on $repo $tag" >&2; exit 1; }
	done
	unzip -o -q "$tmp"/*.zip -d "$dest"
	chmod +x "$dest/$exe" 2>/dev/null || true
	rm -rf "$tmp"
	echo "install-tools: installed $exe ($tag)"
}

rojo_v="$(pin rojo)"
stylua_v="$(pin stylua)"
selene_v="$(pin selene)"
luaulsp_v="$(pin luau-lsp)"

case "$os" in
	linux)
		fetch rojo-rbx/rojo "v$rojo_v" "rojo-$rojo_v-linux-x86_64.zip" rojo
		fetch JohnnyMorganz/StyLua "v$stylua_v" "stylua-linux-x86_64.zip" stylua
		fetch Kampfkarren/selene "$selene_v" "selene-$selene_v-linux.zip" selene
		fetch JohnnyMorganz/luau-lsp "$luaulsp_v" "luau-lsp-linux-x86_64.zip" luau-lsp
		;;
	windows)
		fetch rojo-rbx/rojo "v$rojo_v" "rojo-$rojo_v-windows-x86_64.zip" rojo
		fetch JohnnyMorganz/StyLua "v$stylua_v" "stylua-windows-x86_64.zip" stylua
		fetch Kampfkarren/selene "$selene_v" "selene-$selene_v-windows.zip" selene
		fetch JohnnyMorganz/luau-lsp "$luaulsp_v" "luau-lsp-win64.zip" luau-lsp
		;;
	macos)
		fetch rojo-rbx/rojo "v$rojo_v" "rojo-$rojo_v-macos-aarch64.zip" rojo
		fetch JohnnyMorganz/StyLua "v$stylua_v" "stylua-macos-aarch64.zip" stylua
		fetch Kampfkarren/selene "$selene_v" "selene-$selene_v-macos.zip" selene
		fetch JohnnyMorganz/luau-lsp "$luaulsp_v" "luau-lsp-macos.zip" luau-lsp
		;;
esac

echo "$dest"
