#!/usr/bin/env bash
# Builds a Folia-enabled Shopkeepers jar from the pinned upstream submodule
# plus the patches in ./patches, without modifying the submodule checkout.
#
# Usage:
#   scripts/build.sh [output-jar]
# Env:
#   BUILD_TASK   gradle task to run (default: :shopkeepers-dist:assemble)
#   SKIP_TESTS   kept for parity; assemble already does not run tests
#
# Install Spigot API artifacts once via Shopkeepers/scripts/installSpigotDependencies.sh
# on a fresh checkout.
set -euo pipefail

root_dir=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
source "${root_dir}/scripts/prepare-source.sh"
build_task=${BUILD_TASK:-:shopkeepers-dist:assemble}
output=${1:-"${root_dir}/dist/Shopkeepers-folia.jar"}
build_flags=()
if [[ "${PAPER_ONLY:-0}" == 1 ]]; then
  build_flags+=(-PpaperOnly=true)
  if [[ -n "${PAPER_ADAPTER:-}" ]]; then
    build_flags+=("-PpaperAdapter=${PAPER_ADAPTER}")
  fi
fi

build_dir=$(mktemp -d "${TMPDIR:-/tmp}/shopkeepers-build.XXXXXXXX")
source_dir="${build_dir}/source"
cleanup() { rm -rf "${build_dir}"; }
trap cleanup EXIT

prepare_patched_source "${root_dir}" "${source_dir}"

chmod +x "${source_dir}/gradlew" 2>/dev/null || true
( cd "${source_dir}" && ./gradlew clean "${build_task}" "${build_flags[@]}" ${GRADLE_ARGS:-} )

# Locate the packaged plugin jar and confirm it is a real Shopkeepers plugin
# (contains plugin.yml) before copying. Guards against source/javadoc classifiers
# and against a missing build output.
jar=""
while IFS= read -r candidate; do
  if [[ -n "${candidate}" ]] && unzip -p "${candidate}" plugin.yml 2>/dev/null | grep -q '^name: Shopkeepers'; then
    jar="${candidate}"
    break
  fi
done < <(find "${source_dir}/modules/dist/build/libs" -maxdepth 1 -type f -name 'Shopkeepers-*.jar' \
           ! -name '*-sources.jar' ! -name '*-javadoc.jar' 2>/dev/null)

if [[ -n "${jar}" ]]; then
  mkdir -p "$(dirname "${output}")"
  cp "${jar}" "${output}"
  echo "Built ${output}"
else
  echo "Task '${build_task}' produced no plugin jar; skipping copy."
fi
