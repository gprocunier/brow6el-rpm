#!/usr/bin/env bash
set -euo pipefail

spec=$(realpath -- "${1:-brow6el.spec}")
outdir=$(realpath -m -- "${2:-dist}")
topdir=$(mktemp -d)
trap 'rm -rf -- "$topdir"' EXIT
mkdir -p "$topdir/SOURCES" "$outdir"
cd "$topdir/SOURCES"

macro() {
    awk -v key="$1" '$1 == "%global" && $2 == key {print $3; exit}' "$spec"
}

fetch() {
    curl -fsSL --retry 3 --proto '=https' "$1" -o "$2"
    printf '%s  %s\n' "$3" "$2" | sha256sum --check
}

commit=$(macro upstream_commit)
[[ $commit =~ ^[0-9a-f]{40}$ ]]
fetch "https://codeberg.org/janantos/brow6el/archive/$commit.tar.gz" \
    "$commit.tar.gz" "$(macro upstream_sha256)"
cef="cef_binary_$(macro cef_version)_linux64_minimal.tar.bz2"
fetch "https://cef-builds.spotifycdn.com/${cef//+/%2B}" "$cef" "$(macro cef_sha256)"

rpmbuild -bs --define "_topdir $topdir" --define 'dist %{nil}' "$spec"
rpm --checksig --nosignature "$topdir"/SRPMS/*.src.rpm
install -m0644 "$topdir"/SRPMS/*.src.rpm "$outdir/"
