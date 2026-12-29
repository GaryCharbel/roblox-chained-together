#!/usr/bin/env bash
# Repository policy checks. Exits non-zero with a clear message for each rule that fails.
set -uo pipefail

root="$(cd "$(dirname "$0")/.." && pwd)"
cd "$root" || exit 1
fail=0

problem() {
	echo "POLICY: $1" >&2
	echo "        fix: $2" >&2
	fail=1
}

# 1. README.md is the only tracked Markdown file
extra_md="$(git ls-files '*.md' '*.MD' | grep -vx 'README.md' || true)"
if [ -n "$extra_md" ]; then
	problem "Markdown files other than README.md are tracked:
$extra_md" "git rm --cached <file> (they stay local; see .gitignore)"
fi

# 2. The ignore rules that keep local docs out of the repo are present
grep -qx '\*\.md' .gitignore || problem ".gitignore is missing the '*.md' rule" "add a line '*.md' to .gitignore"
grep -qx '!README\.md' .gitignore || problem ".gitignore is missing the '!README.md' rule" "add a line '!README.md' to .gitignore"

# 3. No Studio place or model files are tracked (src/ is the source of truth)
places="$(git ls-files '*.rbxl' '*.rbxlx' '*.rbxm' '*.rbxmx' || true)"
if [ -n "$places" ]; then
	problem "Studio place/model files are tracked:
$places" "git rm --cached <file>; keep code in src/"
fi

# 3b. No embedded git repositories (gitlinks) are tracked, e.g. a local worktree added by accident
gitlinks="$(git ls-files -s | awk '$1 == "160000" { print $4 }' || true)"
if [ -n "$gitlinks" ]; then
	problem "embedded git repositories are tracked:
$gitlinks" "git rm --cached <path>, and add the folder to .gitignore"
fi

# 4. Required files exist
for f in LICENSE .gitignore README.md default.project.json rokit.toml stylua.toml selene.toml; do
	[ -f "$f" ] || problem "required file '$f' is missing" "restore $f"
done

# 5. Every path in every Rojo project file exists
for project in *.project.json; do
	[ -e "$project" ] || continue # no project files at all (rule 4 reports the missing default)
	paths="$(grep -oE '"\$path"[[:space:]]*:[[:space:]]*"[^"]+"' "$project" | sed -E 's/.*"([^"]+)"$/\1/')"
	for p in $paths; do
		[ -e "$p" ] || problem "$project points to '$p', which does not exist" "create $p or fix the path"
	done
done

if [ "$fail" -eq 0 ]; then
	echo "policy: all checks passed"
fi
exit "$fail"
