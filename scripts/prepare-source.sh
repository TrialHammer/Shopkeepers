#!/usr/bin/env bash
# Shared by build.sh and check-patches.sh.

prepare_patched_source() {
  local root_dir=$1 source_dir=$2
  local upstream_dir="${root_dir}/Shopkeepers" revision patch_file

  # Resolve the gitlink from the index, like git submodule update does.
  if ! revision=$(git -C "${root_dir}" rev-parse --verify ':Shopkeepers' 2>/dev/null) ||
     [[ ! -e "${upstream_dir}/.git" ]] ||
     ! git -C "${upstream_dir}" cat-file -e "${revision}^{commit}" 2>/dev/null; then
    echo 'The pinned Shopkeepers submodule commit is not available.' >&2
    echo 'Run git submodule update --init --recursive from the repository root.' >&2
    return 1
  fi

  # Build from the gitlink, never from local changes or the submodule's current HEAD.
  git clone --quiet --shared --no-checkout -- "${upstream_dir}" "${source_dir}"
  git -C "${source_dir}" checkout --quiet --detach "${revision}"

  for patch_file in "${root_dir}"/patches/*.patch; do
    [[ -e "${patch_file}" ]] || continue
    git -C "${source_dir}" apply --check "${patch_file}"
    git -C "${source_dir}" apply "${patch_file}"
    echo "OK: $(basename "${patch_file}")"
  done
}
