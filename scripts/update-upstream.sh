#!/usr/bin/env bash
set -euo pipefail

spec=brow6el.spec
upstream=https://codeberg.org/janantos/brow6el
tag=$(curl -fsSL --retry 3 https://codeberg.org/api/v1/repos/janantos/brow6el/releases/latest |
    jq -er 'select(.draft != true and .prerelease != true) | .tag_name')
[[ $tag =~ ^v[0-9]+\.[0-9]+\.[0-9]+$ ]] || { echo "Unsupported release tag" >&2; exit 1; }
version=${tag#v}
current=$(awk '$1 == "Version:" {print $2; exit}' "$spec")
if [[ $current == "$version" || $(printf '%s\n' "$version" "$current" | sort -V | tail -1) != "$version" ]]; then
    echo "Already tracking brow6el $current."
    exit 0
fi

# Prefer the commit behind an annotated tag.
commit=$(git ls-remote --exit-code "$upstream.git" "refs/tags/$tag" "refs/tags/$tag^{}" |
    awk 'NR == 1 || /\^\{\}$/ {commit=$1} END {print commit}')
[[ $commit =~ ^[0-9a-f]{40}$ ]]
work=$(mktemp -d)
trap 'rm -rf -- "$work"' EXIT
archive="$work/source.tar.gz"
curl -fsSL --retry 3 --proto '=https' "$upstream/archive/$commit.tar.gz" -o "$archive"
cef=$(awk '$2 == "cef_version" {print $3; exit}' "$spec")
expected=$(tar -xOzf "$archive" brow6el/.forgejo/workflows/build_appimage.yaml |
    awk '$1 == "CEF_VERSION:" {gsub(/"/, "", $2); print $2}')
if [[ -z $cef || $expected != "$cef" ]]; then
    echo "Review the upstream CEF version and update cef_version and cef_sha256." >&2
    exit 1
fi
checksum=$(sha256sum "$archive" | cut -d ' ' -f 1)
today=$(LC_ALL=C date -u '+%a %b %d %Y')
sed -i -E \
    -e "s/^%global upstream_commit .*/%global upstream_commit $commit/" \
    -e "s/^%global upstream_sha256 .*/%global upstream_sha256 $checksum/" \
    -e "s/^Version:.*/Version:        $version/" \
    -e 's/^Release:.*/Release:        1%{?dist}/' \
    -e "/^%changelog$/a * $today Greg Procunier <49077358+gprocunier@users.noreply.github.com> - $version-1\n- Update to upstream $tag\n" \
    "$spec"
