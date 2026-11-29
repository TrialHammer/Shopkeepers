#!/usr/bin/env bash
# Verify that every patch in patches/ applies cleanly to the pristine vendored
# upstream tree at HEAD:Shopkeepers. Does not touch the working tree.
set -euo pipefail
root_dir=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
tmp=$(mktemp -d "${TMPDIR:-/tmp}/shopkeepers-check.XXXXXXXX")
cleanup() { rm -rf "$tmp"; }
trap cleanup EXIT
git -C "$root_dir" archive HEAD:Shopkeepers | tar -x -C "$tmp"
shopt -s nullglob
for patch_file in "$root_dir"/patches/*.patch; do
  git -C "$tmp" apply --check "$patch_file"
  git -C "$tmp" apply "$patch_file"
  echo "OK: $(basename "$patch_file")"
done
echo "All patches apply cleanly to HEAD:Shopkeepers."
