#!/usr/bin/env bash

# Checks the `forc` and `fuel-core` versions that the repository states:
#
# - `fuel-toolchain.toml` names the `forc` and the `fuel-core` that the
#   repository is built and tested with. CI installs those versions.
# - Every library has a `forc-version` in its `Forc.toml`, the oldest `forc`
#   that it can be built with, and it is not newer than the one above.
# - The README, the docs and `scripts/build.sh` name the versions of
#   `fuel-toolchain.toml`.

set -euo pipefail

status=0

error() {
    echo "error: $*" >&2
    status=1
}

toolchain_forc="$(sed -n 's/^forc *= *"\(.*\)".*/\1/p' fuel-toolchain.toml)"
toolchain_fuel_core="$(sed -n 's/^fuel-core *= *"\(.*\)".*/\1/p' fuel-toolchain.toml)"

if [[ -z "$toolchain_forc" || -z "$toolchain_fuel_core" ]]; then
    echo "error: fuel-toolchain.toml does not name a \`forc\` and a \`fuel-core\` version" >&2
    exit 1
fi

for manifest in libs/*/Forc.toml; do
    minimum="$(sed -n 's/^forc-version *= *"\(.*\)".*/\1/p' "$manifest")"
    if [[ -z "$minimum" ]]; then
        error "$manifest has no \`forc-version\`"
    elif [[ "$(printf '%s\n%s\n' "$minimum" "$toolchain_forc" | sort -V | tail -n 1)" != "$toolchain_forc" ]]; then
        error "$manifest: \`forc-version\` is $minimum, which is newer than the $toolchain_forc of fuel-toolchain.toml"
    fi
done

# The places that name a version that the repository is built with. Each of
# them must name the version of `fuel-toolchain.toml`.
#
# Usage: check_stated_version <file> <pattern> <component> <expected version>
check_stated_version() {
    local file="$1" pattern="$2" component="$3" expected="$4" found=0 line version

    while IFS=: read -r line version; do
        found=1
        if [[ "$version" != "$expected" ]]; then
            error "$file:$line: names $component $version, but fuel-toolchain.toml has $expected"
        fi
    done < <(grep -n -o "$pattern" "$file" | sed 's/^\([0-9]*\):.*[^0-9.]\([0-9][0-9.]*[0-9]\)$/\1:\2/')

    if [[ "$found" -eq 0 ]]; then
        error "$file: found no $component version matching '$pattern'"
    fi
}

check_stated_version README.md 'crates\.io/crates/forc/[0-9.]*[0-9]' forc "$toolchain_forc"
check_stated_version README.md 'badge/forc-v[0-9.]*[0-9]' forc "$toolchain_forc"
check_stated_version README.md '`forc v[0-9.]*[0-9]' forc "$toolchain_forc"
check_stated_version README.md '`fuel-core v[0-9.]*[0-9]' fuel-core "$toolchain_fuel_core"
check_stated_version docs/book/src/getting_started/index.md '`forc v[0-9.]*[0-9]' forc "$toolchain_forc"
check_stated_version docs/book/src/getting_started/index.md '`fuel-core v[0-9.]*[0-9]' fuel-core "$toolchain_fuel_core"
check_stated_version scripts/build.sh 'FORC_VERSION="[0-9.]*[0-9]' forc "$toolchain_forc"

if [[ "$status" -eq 0 ]]; then
    echo "The repository is built with forc $toolchain_forc and fuel-core $toolchain_fuel_core, and every library states its minimum forc."
fi

exit "$status"
