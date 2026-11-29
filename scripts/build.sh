#!/usr/bin/env bash
# Builds a Folia-enabled Shopkeepers jar from the pristine upstream tree plus the
# patches in ./patches (same model as ProjectKorra's scripts/build.sh: the working
# tree is never mutated; patches are applied to a throwaway export of HEAD).
#
# Usage:
#   scripts/build.sh [output-jar]
# Env:
#   BUILD_TASK   gradle task to run (default: :shopkeepers-dist:assemble)
#   SKIP_TESTS   kept for parity; assemble already does not run tests
#
# Prerequisite (same as the upstream build.sh): Spigot API artifacts must be
# installed once via ./scripts/installSpigotDependencies.sh on a fresh checkout.
set -euo pipefail

root_dir=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
build_task=${BUILD_TASK:-:shopkeepers-dist:assemble}
output=${1:-"${root_dir}/dist/Shopkeepers-folia.jar"}

build_dir=$(mktemp -d "${TMPDIR:-/tmp}/shopkeepers-build.XXXXXXXX")
source_dir="${build_dir}/source"
cleanup() { rm -rf "${build_dir}"; }
trap cleanup EXIT

mkdir -p "${source_dir}"
# Export exactly the tracked upstream tree so local working-tree state cannot leak in.
git -C "${root_dir}" archive HEAD:Shopkeepers | tar -x -C "${source_dir}"

# Gradle derives its build version from `git rev-parse --short HEAD`; give the
# throwaway export its own repository so the build works outside the main checkout.
git -C "${source_dir}" init -q
git -C "${source_dir}" -c user.email=build@local -c user.name=build add -A
git -C "${source_dir}" -c user.email=build@local -c user.name=build commit -qm "pristine upstream"

# Apply the Folia support patches.
shopt -s nullglob
for patch_file in "${root_dir}"/patches/*.patch; do
  git -C "${source_dir}" apply --check "${patch_file}"
  git -C "${source_dir}" apply "${patch_file}"
done
git -C "${source_dir}" -c user.email=build@local -c user.name=build add -A
git -C "${source_dir}" -c user.email=build@local -c user.name=build commit -qm "apply Folia patches"

chmod +x "${source_dir}/gradlew" 2>/dev/null || true
( cd "${source_dir}" && ./gradlew clean "${build_task}" ${GRADLE_ARGS:-} )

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
