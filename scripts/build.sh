#!/usr/bin/env bash
# Build a reproducible store package (zip) for one browser, or for all of them.
#
#   scripts/build.sh [chrome|edge|firefox|all]   (default: all)
#
# Output: dist/simple-suspender-<browser>-<version>.zip and dist/SHA256SUMS.
#
# The zip holds the extension folder exactly as it is in git, nothing else:
# no bundler, no minifier, no generated code. File order, timestamps and
# permissions are fixed, so building the same commit twice (on any machine
# with Info-ZIP `zip`) gives byte-identical zips. See PUBLISHING.md.
set -euo pipefail

# ---------------------------------------------------------------------------
# Which source folder each store gets. This is the only place to change if
# the folder layout changes.
source_dir_for() {
  case "$1" in
    chrome)  echo "manifest-v3" ;;
    edge)    echo "manifest-v3" ;;
    firefox) echo "manifest-v2" ;;
    *) echo "unknown browser: $1" >&2; return 1 ;;
  esac
}
ALL_BROWSERS=(chrome edge firefox)
# ---------------------------------------------------------------------------

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
cd "$repo_root"
dist="$repo_root/dist"
mkdir -p "$dist"

export TZ=UTC LC_ALL=C

manifest_version() {
  jq -er '.version' "$1/manifest.json"
}

build_one() {
  local browser="$1" src version out stage
  src="$(source_dir_for "$browser")"
  version="$(manifest_version "$src")"
  out="$dist/simple-suspender-$browser-$version.zip"
  # Fixed timestamp: time of the last commit that touched the source folder
  # (so README-only commits don't change the zip), unless SOURCE_DATE_EPOCH is set.
  local epoch="${SOURCE_DATE_EPOCH:-$(git log -1 --format=%ct -- "$src")}"

  # Package only files tracked by git, so stray local files never ship.
  stage="$(mktemp -d)"
  git ls-files -z -- "$src" | while IFS= read -r -d '' f; do
    rel="${f#"$src"/}"
    mkdir -p "$stage/$(dirname "$rel")"
    cp "$f" "$stage/$rel"
  done

  # Normalise metadata that would otherwise differ between machines.
  find "$stage" -type d -exec chmod 755 {} +
  find "$stage" -type f -exec chmod 644 {} +
  find "$stage" -exec touch -h -d "@$epoch" {} +

  rm -f "$out"
  # -X: no extra attributes (uid/gid, extended timestamps); -D: no dir entries.
  (cd "$stage" && find . -type f | sed 's|^\./||' | sort | zip -X -D -q -9 "$out" -@)
  rm -rf "$stage"
  echo "built $out (from $src/)"
}

target="${1:-all}"
if [[ "$target" == "all" ]]; then
  for b in "${ALL_BROWSERS[@]}"; do build_one "$b"; done
else
  build_one "$target"
fi

(cd "$dist" && sha256sum simple-suspender-*.zip > SHA256SUMS && cat SHA256SUMS)
