#!/usr/bin/env bash
# Check that a package downloaded from a store contains exactly the source
# code in this repository (or in a GitHub release zip).
#
#   scripts/verify-package.sh <store-package.crx|.xpi|.zip> <source-folder|release.zip>
#
# Stores re-package what we upload: Chrome/Edge wrap it in a signed .crx and
# add _metadata/, Firefox signs it into an .xpi and adds META-INF/. Those
# store-added signature folders are ignored; every other file must match
# byte for byte, with nothing missing and nothing extra.
set -euo pipefail

if [[ $# -ne 2 ]]; then
  sed -n '2,11p' "$0" | sed 's/^# \{0,1\}//'
  exit 2
fi

store_pkg="$1" reference="$2"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT
mkdir -p "$work/store" "$work/ref"

# unzip warns (exit 1) about the CRX header in front of the zip data; that's expected.
unzip -qo "$store_pkg" -d "$work/store" || [[ $? -eq 1 ]]
rm -rf "$work/store/_metadata" "$work/store/META-INF"

if [[ -d "$reference" ]]; then
  cp -R "$reference/." "$work/ref/"
else
  unzip -qo "$reference" -d "$work/ref"
fi

if diff -r "$work/ref" "$work/store"; then
  echo "OK: $store_pkg matches $reference"
else
  echo "MISMATCH: $store_pkg differs from $reference (see diff above)" >&2
  exit 1
fi
