# superpowers-plus-marketplace

Claude Code plugin marketplace for [superpowers-plus](https://github.com/bordenet/superpowers-plus). The plugin includes engineering, productivity, writing, wiki, issue-tracking, observability, security, research, and experimental skills. It includes skills from Jesse Vincent’s [obra/superpowers](https://github.com/obra/superpowers).

## Install

Run the following commands in Claude Code.

```text
/plugin marketplace add bordenet/superpowers-plus-marketplace
/plugin install superpowers-plus@superpowers-plus-marketplace
```

Restart Claude Code. Run `claude plugin details superpowers-plus@superpowers-plus-marketplace` to check the native skills inventory. The plugin also provides the `find_skills`, `use_skill`, and `match_skills` MCP tools. The MCP server requires Node.js on your PATH. The marketplace package includes the server’s locked dependencies.

For shell commands and editor integrations, use the upstream installer documented in the [installation guide](https://github.com/bordenet/superpowers-plus/blob/main/docs/INSTALLATION.md).

## Publish a marketplace update

The **Publish Marketplace Plugin** workflow builds from upstream `main` and runs the MCP smoke test before publishing. It runs when upstream sends a version update, when marketplace packaging changes land, and daily to pick up upstream commits that keep the same version. Run it manually for an immediate refresh after a promotion.

The catalog pins an exact commit on the generated `plugin-distribution` branch. Each package version includes the upstream commit and builder identifiers so users can refresh even when the upstream version stays the same.

## Local validation

Run these commands from the marketplace checkout with Node, npm, jq, and Claude Code installed.

```bash
source_repo=/path/to/superpowers-plus
output_root=$(mktemp -d)
scripts/build-plugin.sh "$source_repo" origin/main "$output_root/plugin"
claude plugin validate "$output_root/plugin"
claude --plugin-dir "$output_root/plugin" plugin details superpowers-plus
```

## Support and license

Report marketplace problems in [marketplace issues](https://github.com/bordenet/superpowers-plus-marketplace/issues). The marketplace metadata is MIT licensed. Plugin code and skills retain their upstream licenses.
