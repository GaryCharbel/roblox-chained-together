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

# Each place has its own Rojo project; check each one's code against its own DataModel.
check() {
	local project="$1"
	shift
	local map="$cache/sourcemap-${project%%.*}.json"
	rojo sourcemap "$project" --output "$map" >/dev/null
	echo "typecheck: $project"
	luau-lsp analyze \
		--platform=roblox \
		--sourcemap="$map" \
		--definitions=@roblox="$defs" \
		--flag:LuauSolverV2=false \
		"$@"
}

# Lobby place, then the climb place (Server Authority simulation).
lobby_dirs=(src/first src/shared src/client src/server tests)
climb_dirs=(src/simulation src/climb)

# Every source folder must be checked by one of the lists above; a new folder that isn't
# would otherwise be skipped silently.
for dir in src/*/; do
	dir="${dir%/}"
	case " ${lobby_dirs[*]} ${climb_dirs[*]} " in
	*" $dir "*) ;;
	*)
		echo "typecheck: $dir is not type-checked. Add it to lobby_dirs or climb_dirs in scripts/typecheck.sh." >&2
		exit 1
		;;
	esac
done

check default.project.json "${lobby_dirs[@]}"
check climb.project.json "${climb_dirs[@]}"
# Editors read sourcemap.json; keep it on the lobby project.
rojo sourcemap default.project.json --output sourcemap.json >/dev/null
echo "typecheck: no type errors"
