#!/usr/bin/env bash
set -euo pipefail

if [[ $# -ne 1 ]]; then
    echo "Usage: $0 BUILT_PLUGIN_DIRECTORY" >&2
    exit 2
fi

bundle=$(cd "$1" && pwd)
catalog_root=$(git rev-parse --show-toplevel)
cd "$catalog_root"
catalog=.claude-plugin/marketplace.json
branch=plugin-distribution

git diff --quiet
git diff --cached --quiet
test "$(git branch --show-current)" = main
test -f "$bundle/.claude-plugin/plugin.json"
test -f "$bundle/mcp/node_modules/@modelcontextprotocol/sdk/package.json"
test ! -e "$bundle/.git"

git -C "$bundle" init --quiet --initial-branch="$branch"
remote_ref=$(git ls-remote --heads origin "refs/heads/$branch")
if [[ -n "$remote_ref" ]]; then
    git fetch origin "refs/heads/$branch:refs/remotes/origin/$branch"
    git -C "$bundle" fetch "$catalog_root" "refs/remotes/origin/$branch"
    git -C "$bundle" reset --soft FETCH_HEAD
fi

for repo in "$catalog_root" "$bundle"; do
    git -C "$repo" config user.name 'github-actions[bot]'
    git -C "$repo" config user.email '41898282+github-actions[bot]@users.noreply.github.com'
done

version=$(jq -er .version "$bundle/.claude-plugin/plugin.json")
git -C "$bundle" add --force --all
if ! git -C "$bundle" diff --cached --quiet; then
    git -C "$bundle" commit -m "Build superpowers-plus $version"
fi
package_sha=$(git -C "$bundle" rev-parse HEAD)
git fetch "$bundle" "refs/heads/$branch"

tmp=$(mktemp)
trap 'rm -f -- "$tmp"' EXIT
description=$(jq -er .description "$bundle/.claude-plugin/plugin.json")
jq --arg v "$version" --arg description "$description" --arg sha "$package_sha" --arg ref "$branch" '
  .metadata.description = $description |
  (.plugins[] | select(.name == "superpowers-plus")) |= (
    .version = $v |
    .description = $description |
    .source = {
      source: "url",
      url: "https://github.com/bordenet/superpowers-plus-marketplace.git",
      ref: $ref,
      sha: $sha
    }
  )
' "$catalog" > "$tmp"
cat "$tmp" > "$catalog"
git add "$catalog"
if ! git diff --cached --quiet; then
    git commit -m "Publish superpowers-plus $version"
fi

# The catalog and the commit it refers to become visible together.
git push --atomic origin HEAD:refs/heads/main "$package_sha:refs/heads/$branch"
