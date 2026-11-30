#!/usr/bin/env bash
# Verify that every patch applies cleanly to the pinned Shopkeepers submodule commit.
set -euo pipefail
root_dir=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
source "${root_dir}/scripts/prepare-source.sh"
tmp=$(mktemp -d "${TMPDIR:-/tmp}/shopkeepers-check.XXXXXXXX")
cleanup() { rm -rf "$tmp"; }
trap cleanup EXIT
prepare_patched_source "$root_dir" "$tmp/source"
echo "All patches apply cleanly to the pinned Shopkeepers submodule commit."
