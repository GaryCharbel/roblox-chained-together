#!/usr/bin/env bash
# Type-checks all Luau code with luau-lsp against Roblox's API types and the Rojo DataModel.
# Uses the luau-lsp version pinned in rokit.toml, and the type definitions from that same release.
set -euo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
cd "$root"
cache="$root/.tools/types"
mkdir -p "$cache"

version="$(grep -iE '^luau-lsp[[:space:]]*=' rokit.toml | sed -E 's/.*@([^"]+)".*/\1/')"
if [ -z "$version" ]; then
	echo "typecheck: luau-lsp is not pinned in rokit.toml" >&2
	exit 1
fi

defs="$cache/globalTypes-$version.d.luau"
if [ ! -s "$defs" ]; then
	echo "typecheck: fetching Roblox type definitions for luau-lsp $version"
	gh api -H "Accept: application/vnd.github.raw" \
		"repos/JohnnyMorganz/luau-lsp/contents/scripts/globalTypes.d.luau?ref=$version" >"$defs.tmp"
	mv "$defs.tmp" "$defs"
fi

rojo sourcemap default.project.json --output sourcemap.json

luau-lsp analyze \
	--platform=roblox \
	--sourcemap=sourcemap.json \
	--definitions=@roblox="$defs" \
	--flag:LuauSolverV2=false \
	src tests
echo "typecheck: no type errors"
