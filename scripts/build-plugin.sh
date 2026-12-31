#!/usr/bin/env bash
set -euo pipefail

if [[ $# -ne 3 ]]; then
    echo "Usage: $0 UPSTREAM_CHECKOUT REVISION OUTPUT_DIRECTORY" >&2
    exit 2
fi

icon=$(cd "$(dirname "$0")" && pwd)/plugin-icon.png
builder=$(git hash-object "$0" "$icon" | git hash-object --stdin)
upstream=$1
revision=$(git -C "$upstream" rev-parse --verify --end-of-options "$2^{commit}")
output=$3
mkdir -- "$output"
output=$(cd "$output" && pwd)
git -C "$upstream" archive "$revision" | tar -x -C "$output"

# Keep the original skills for MCP discovery. Claude Code reads the native
# copies below and ignores contributor guidance at the plugin root.
cd "$output"
rm -rf -- .github
rm -f -- .claude-plugin/marketplace.json CLAUDE.md
cp "$icon" .claude-plugin/icon.png
cp -R skills plugin-skills
shopt -s nullglob
groups=()
for group in plugin-skills/*/; do
    [[ ${group##plugin-skills/} != _* ]] || continue
    groups+=("./${group%/}")
    for entry in "$group"*/skill.md; do
        [[ ${entry#"$group"} != _* ]] || continue
        directory=${entry%/skill.md}
        mv -- "$entry" "$directory/SKILL.md"
    done
done

version=$(jq -er .version .claude-plugin/plugin.json)
[[ $version =~ ^[0-9]+\.[0-9]+\.[0-9]+$ ]]
package_version="$version+${revision:0:12}.${builder:0:8}"
printf '%s\n' "${groups[@]}" | jq -Rn '[inputs]' > plugin-skill-paths.json
jq --arg version "$package_version" --slurpfile paths plugin-skill-paths.json \
    'del(.components, .skills) | .version = $version | .skills = $paths[0]' \
    .claude-plugin/plugin.json > plugin-manifest.json
mv -- plugin-manifest.json .claude-plugin/plugin.json
rm -- plugin-skill-paths.json

# The bundled plugin is installed by Git checkout. Claude Code does not run
# npm install for it, and stdio cannot carry npm's console output.
jq '.mcpServers["superpowers-plus"] |= (
    .args = ["${CLAUDE_PLUGIN_ROOT}/mcp/superpowers-mcp.js"] |
    .env.PERSONAL_SKILLS_DIR = "${CLAUDE_PLUGIN_ROOT}/skills"
)' .mcp.json > plugin-mcp.json
mv -- plugin-mcp.json .mcp.json

npm ci --prefix mcp --omit=dev --ignore-scripts --no-audit --no-fund
PERSONAL_SKILLS_DIR="$output/skills" SUPERPOWERS_SKILLS_DIR=/dev/null npm --prefix mcp test
