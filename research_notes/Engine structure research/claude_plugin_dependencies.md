# Claude Code skills and plugins: packaging, installation and dependency declaration (as of 21 Oct 2026)

Verification labels: **[V]** = read directly in the primary source on 2026-10-21; **[U]** = secondary or mirror source, not checked against the primary. Claude Code docs carry version gates (v2.1.2xx); Claude Code moves fast, so re-check before the IT handover.

## Plugin structure and plugin.json fields; is there a dependency field; how are versions pinned?

### Takeaway
Yes. `plugin.json` now has a first-class `dependencies` field that accepts semver ranges, resolved against git tags named `<plugin>--v<version>`. Only `name` is required. A plugin that has `version` set is pinned to that string until the author changes it.

### Cited Findings
- [V] The manifest lives at `.claude-plugin/plugin.json` and is optional. All other files go at the plugin root (`skills/`, `commands/`, `agents/`, `hooks/hooks.json`, `.mcp.json`, `.lsp.json`, `bin/`, `settings.json`). — [Plugin manifest reference](https://code.claude.com/docs/en/plugins-reference)
- [V] Top-level fields: `$schema`, `name` (the only required field, kebab-case, namespaces all components as `plugin:component`), `displayName`, `version`, `description`, `author` {`name`, `email`, `url`}, `homepage`, `repository`, `license`, `keywords`, `metadata`, `icon`, `documentationUrl`, `supportUrl`, `privacyPolicyUrl`, `termsOfServiceUrl`, `defaultEnabled`, `dependencies`, `settings`, `userConfig`, `types`, `channels`, `skills`, `commands`, `agents`, `hooks`, `mcpServers`, `lspServers`, `outputStyles`, `workflows`, `experimental` (`themes`, `monitors`, `evals`). Unknown top-level keys are stripped, and `claude plugin validate` reports them as warnings. — [Plugin manifest reference](https://code.claude.com/docs/en/plugins-reference)
- [V] `version` is "Setting it keeps users on that version until you change it". It is not checked against semver. — [Plugin manifest reference](https://code.claude.com/docs/en/plugins-reference)
- [V] Each `dependencies` entry takes one of three forms: `"name"`, `"name@marketplace"`, or `{ "name", "marketplace", "version" }`. Bare names resolve in the declaring plugin's own marketplace. — [Plugin manifest reference](https://code.claude.com/docs/en/plugins-reference)
- [V] `version` is an npm node-semver range, for example `~2.1.0`, `^2.0`, `>=1.4` or `=2.1.0`. The dependency installs at the highest git tag that satisfies the range. Tags must be named `<plugin-name>--v<version>`, and `claude plugin tag --push` creates them. Pre-releases are excluded unless the range opts in (for example `^2.0.0-0`). — [Plugin dependencies](https://code.claude.com/docs/en/plugins/dependencies)
- [V] With no constraint, a dependency follows whatever its marketplace currently serves. The docs warn that a dependency release that renames a tool "breaks for everyone who updates". — [Plugin dependencies](https://code.claude.com/docs/en/plugins/dependencies)
- [V] Installing a plugin also installs its missing declared dependencies. So do `/reload-plugins`, auto-update, re-running install and `claude plugin marketplace add`. — [Plugin dependencies](https://code.claude.com/docs/en/plugins/dependencies)
- [V] The "Bundle plugins for a team" pattern is a plugin with only `name` plus `dependencies`. Installing it installs the whole set. — [Plugin dependencies](https://code.claude.com/docs/en/plugins/dependencies)
- [V] Cross-marketplace dependencies are refused unless the root marketplace's `marketplace.json` lists the target in `allowCrossMarketplaceDependenciesOn`. The exception is a dependency the user has already installed and enabled at the same scope. If the dependency is declared in `plugin.json` and is not allowed, the install "completes without the dependency and your plugin then fails to load". — [Plugin dependencies](https://code.claude.com/docs/en/plugins/dependencies)
- [V] Failure modes: with its own repo and no tag satisfying the range, the install fails with "has no git tag satisfying". With a relative-path plugin out of range, the plugin stays disabled and shows `Requires "x@m" ~2.1.0, installed 3.0.0`. Conflicting ranges fail with "has conflicting version requirements". — [Plugin dependencies](https://code.claude.com/docs/en/plugins/dependencies)
- [V] `claude plugin list` shows the version a dependency resolved to, with a commit suffix, for example `2.1.0-8713c5b11005`. `claude plugin prune` removes orphaned auto-installed dependencies. — [Plugin dependencies](https://code.claude.com/docs/en/plugins/dependencies)
- [V] `${CLAUDE_PLUGIN_ROOT}` is the installed copy and changes on every update. `${CLAUDE_PLUGIN_DATA}` (`~/.claude/plugins/data/<id>/`) persists and is the place for things such as node_modules. — [Plugin manifest reference](https://code.claude.com/docs/en/plugins-reference)
- [U] Community: an April 2026 issue (now closed) said plugins have no way to declare runtime dependencies such as Python or Node. Another report says `plugin.json` dependencies never resolve for `--plugin-dir` plugins, which silently disables the plugin (reproduced on v2.1.197). — [claudeissues mirror #53726](https://claudeissues.com/issue/53726-plugin-system-has-no-dependency-management-runtime-dependencies-are-undeclared-a); [claudeissues mirror #72925](https://claudeissues.com/issue/72925-bug-plugin-json-dependencies-never-resolve-for-plugin-dir-plugins-silently-disab)

### Inferences
- The engine can be a plugin whose `dependencies` list the external plugins (for example `sales@knowledge-work-plugins`). Because that is cross-marketplace, the engine's own marketplace.json needs `allowCrossMarketplaceDependenciesOn: ["knowledge-work-plugins"]`, and the version ranges only resolve if the upstream repo uses `<plugin>--v` tags.
- The dependency system is plugin-level only. It does not cover OS tools such as Python or Node. Those still need a `compatibility` line or a setup check.

### Gaps
- I did not check whether anthropics/knowledge-work-plugins publishes `sales--v*` tags. If it does not, a range constraint on it will fail for a relative-path plugin, or fall back to the current copy.
- The current status of the `--plugin-dir` dependency bug was not checked against the docs. The docs now say local copies satisfy dependencies (v2.1.242+ for marketplace-named entries).

## Marketplaces, private GitHub repo, project settings auto-enable

### Takeaway
A marketplace is a repo with `.claude-plugin/marketplace.json`. Private repos work through the user's own git credentials, because Claude Code holds no token. Committing `extraKnownMarketplaces` and `enabledPlugins` in `.claude/settings.json` registers the marketplace once a teammate trusts the folder. Plugins that the marketplace lists from an external source still need an explicit `claude plugin install ... --scope project`.

### Cited Findings
- [V] `marketplace.json` requires `name`, `owner` and `plugins[]`. Each entry needs `name` and `source`. Source types are a relative path, `github` {`repo`}, `git-subdir` {`url`, `path`}, `url`, `archive`, `npm` and `command`. Git sources take `ref` or `sha` to pin. — [Create a marketplace](https://code.claude.com/docs/en/plugin-marketplaces)
- [V] Commands: `claude plugin marketplace add owner/repo` (append `#ref` to pin a branch or tag), `claude plugin install <plugin>@<marketplace>`, `claude plugin validate`, `claude plugin list`, `/reload-plugins`. — [Create a marketplace](https://code.claude.com/docs/en/plugin-marketplaces); [Host a marketplace](https://code.claude.com/docs/en/plugins/host-marketplace)
- [V] Private access: Claude Code "has no git token of its own, and `marketplace.json` has no field for one". Over SSH the key must be in ssh-agent. Over HTTPS a stored credential-helper credential is needed (`gh auth login` then `gh auth setup-git`). Setting `CLAUDE_CODE_PLUGIN_PREFER_HTTPS=1` skips the SSH probe. A `GITHUB_TOKEN` on its own does not authenticate unless it goes through a helper. — [Host a marketplace](https://code.claude.com/docs/en/plugins/host-marketplace)
- [V] Per repository: `claude plugin marketplace add your-org/your-marketplace --scope project` writes `.claude/settings.json`, which you then commit. Example keys: `"extraKnownMarketplaces": {"name": {"source": {"source":"github","repo":"org/repo"}, "autoUpdate": true}}` and `"enabledPlugins": {"plugin@name": true}`. — [Host a marketplace](https://code.claude.com/docs/en/plugins/host-marketplace); [Manage plugins for your organization](https://code.claude.com/docs/en/plugins/org)
- [V] Project `extraKnownMarketplaces` apply only after the workspace trust dialog is accepted, and are silently ignored in an untrusted folder. Relative-path plugins then load. Externally sourced plugins show `Plugin "<name>" is enabled in project settings but isn't installed` until the user runs `claude plugin install <name>@<marketplace> --scope project`. In `-p` or CI runs, set `CLAUDE_CODE_SYNC_PLUGIN_INSTALL=1` so the session waits for installs. — [Manage plugins for your organization](https://code.claude.com/docs/en/plugins/org)
- [V] Auto-update is off by default for third-party marketplaces. Users turn it on in `/plugin`, or an admin turns it on with managed `autoUpdate`. A changed `version` is what triggers the update. If you set `version` and push commits without changing it, users never receive them. Don't set `version` in both plugin.json and the marketplace entry. — [Host a marketplace](https://code.claude.com/docs/en/plugins/host-marketplace)
- [V] For fleets: managed `strictKnownMarketplaces` (allowlist), `blockedMarketplaces`, `disableSideloadFlags`, and `CLAUDE_CODE_PLUGIN_SEED_DIR` for containers and CI. In GitHub Actions a cross-repo private marketplace needs a PAT or app token as `GH_TOKEN` plus `gh auth setup-git`. — [Manage plugins for your organization](https://code.claude.com/docs/en/plugins/org)

### Inferences
- For PHP IT, the simplest reproducible path has three parts:
  1. Commit `.claude/settings.json` with both marketplaces (the private engine marketplace and anthropics/knowledge-work-plugins) and `enabledPlugins`.
  2. Write a README step: run `gh auth setup-git`, trust the folder, then run `claude plugin install engine@php --scope project`. Dependencies follow from that install.
  3. Pin through `version` plus tags.

### Gaps
- There is no lockfile equivalent. Resolved versions are visible in `claude plugin list` but are not written to a committed file (no lockfile was found in the docs).

## Project and user skills; the Agent Skills standard

### Takeaway
The skill folders are `.claude/skills/<name>/SKILL.md` (project, committed), `~/.claude/skills/` (personal) and `<plugin>/skills/`. Neither Claude Code frontmatter nor the agentskills.io spec has a `requires` or `dependencies` field. The nearest fields are free-text `compatibility` and `metadata`.

### Cited Findings
- [V] Locations: Enterprise, Personal `~/.claude/skills/`, Project `.claude/skills/` ("commit it to share"), nested, `--add-dir`, Plugin, and claude.ai sync to `~/.claude/skills/synced/`. Precedence is enterprise > personal > project. Plugin skills are namespaced as `/plugin:skill` and never collide. — [Skills](https://code.claude.com/docs/en/skills)
- [V] Claude Code frontmatter fields: `name`, `description`, `when_to_use`, `argument-hint`, `arguments`, `disable-model-invocation`, `user-invocable`, `allowed-tools`, `disallowed-tools`, `model`, `effort`, `context`, `agent`, `background`, `hooks`, `paths`, `shell`, `metadata`, `license`, `compatibility`. Unknown fields are silently ignored. Outside Claude Code (claude.ai, Skills API) only `name`, `description`, `license`, `compatibility`, `metadata` and `allowed-tools` are accepted, and other keys cause a hard error. — [Skills](https://code.claude.com/docs/en/skills)
- [V] agentskills.io spec: `name` (required, max 64, lowercase, hyphens, must match the directory), `description` (required, max 1024), `license`, `compatibility` (max 500, "environment requirements"), `metadata` (string map), `allowed-tools` (experimental). There is no dependency field. Recommended folders are `scripts/`, `references/` and `assets/`. Keep SKILL.md under 500 lines and reference files one level deep. Validation tool: `skills-ref validate`. — [Agent Skills specification](https://agentskills.io/specification)
- [V] A plugin can expose skills from elsewhere in the same marketplace through symlinks. When the plugin is cached, symlinks that point elsewhere in the marketplace are dereferenced and copied in; symlinks pointing outside the marketplace are skipped. — [Host a marketplace](https://code.claude.com/docs/en/plugins/host-marketplace)

### Inferences
- A plain project skill (no plugin) cannot declare dependencies in a machine-checked way. To get dependencies resolved automatically, the engine has to be a plugin.

### Gaps
- None material.

## Can a skill invoke another skill; what if it is missing; can it load only a section?

### Takeaway
There is no documented way to call another skill directly. Claude may load other skills through the Skill tool by description match, and `/a /b` stacking works at the prompt. A missing skill is simply absent, apart from an error when it is invoked by name while disabled. Loading part of a skill is possible only by pointing at a split-out reference file.

### Cited Findings
- [V] "The docs don't describe a direct mechanism for one skill's body to call another." Claude loads skills on its own through the Skill tool, gated by `Skill(name)` permission rules. Up to six `/skill` invocations can be stacked in one prompt, but only the first loads in `claude -p` or the SDK. `context: fork` runs a skill in a subagent that does not see the conversation. — [Skills](https://code.claude.com/docs/en/skills) (WebFetch summary of a 110k-character page; the last ~10k characters were not read)
- [V] A skill disabled through `skillOverrides` returns an error when invoked by name. — [Skills](https://code.claude.com/docs/en/skills)
- [V] Progressive disclosure: the whole SKILL.md body loads on activation, and `references/` files load only when needed. — [Agent Skills specification](https://agentskills.io/specification)
- [V] Plugin skill bodies can reference `${CLAUDE_PLUGIN_ROOT}`, which is substituted inline, so a skill can point at a file path inside another installed plugin only if it knows that path. — [Plugin manifest reference](https://code.claude.com/docs/en/plugins-reference)

### Inferences
- Engine skills should name the external skill in full (for example `sales:account-research`), describe what to do if it is unavailable, and check for it at the start (fail closed). To use only part of an external skill, either read its `references/` file or vendor the needed section (if the licence allows), citing the upstream version.

### Gaps
- No official statement was found on what Claude does when a SKILL.md instructs it to use a skill that is not installed. In practice it simply isn't listed. Unverified.

## Anthropic knowledge-work-plugins (sales, account-research)

### Takeaway
Published at github.com/anthropics/knowledge-work-plugins (11 plugins). Install with `claude plugin marketplace add anthropics/knowledge-work-plugins` then `claude plugin install sales@knowledge-work-plugins`. The sales plugin includes `account-research` among its 36 skills.

### Cited Findings
- [V] Install commands as above. Commands are namespaced, for example `/sales:call-prep`. The plugins are also available in Cowork at claude.com/plugins. — [knowledge-work-plugins README](https://github.com/anthropics/knowledge-work-plugins)
- [V] The sales skills include `account-research`, `account-context`, `account-plan`, `call-prep`, `draft-outreach`, `lead-triage`, `stakeholder-map`, `competitive-intelligence` and others (36 in total). — [sales/skills](https://github.com/anthropics/knowledge-work-plugins/tree/main/sales/skills)
- [V] Connectors are wired through each plugin's `.mcp.json`. For sales: Slack, HubSpot, Close, Clay, ZoomInfo, Notion, Jira, Fireflies, Microsoft 365. Users can edit them. — [knowledge-work-plugins README](https://github.com/anthropics/knowledge-work-plugins)

### Gaps
- Last commit date and release-tag convention were not checked. There is no versioning guarantee.
- No official "deep-research" or "prospecting" plugin was identified in this repo. Those names may come from other marketplaces, and their sources need confirming.

## Community experience

### Takeaway
There is little first-hand material. What exists concerns dependency-resolution bugs and the missing runtime-dependency declaration (both mirrors, [U]).

### Cited Findings
- [U] The issues on `--plugin-dir` dependency resolution and the missing runtime-dependency field are cited above. — [claudeissues mirror](https://claudeissues.com/issue/72925-bug-plugin-json-dependencies-never-resolve-for-plugin-dir-plugins-silently-disab)
- [U] A third-party summary of dependency handling in claude-plugins-official. — [instagit](https://instagit.com/anthropics/claude-plugins-official/how-do-plugin-dependencies-and-version-constraints-work)

### Gaps
- No HN, Reddit or X threads on team rollout or pinning were reviewed, because of the tool budget.

## Academic evidence on dependency declaration and reproducible setup

### Takeaway
Package-ecosystem research shows that dependency networks keep growing and that transitive dependencies make packages fragile. Semver constraints are how maintainers trade update flow against breakage risk, and lockfiles are needed for reproducibility but are hard to maintain.

### Cited Findings
- Decan, Mens & Grosjean (Empirical Software Engineering 24(1):381–416, 2019) studied seven ecosystems (Cargo, CPAN, CRAN, npm, NuGet, Packagist, RubyGems). Dependency networks grow over time, and a high and increasing share of packages are fragile because of transitive dependencies. — [arXiv 1710.04936](https://arxiv.org/abs/1710.04936)
- Decan, Mens & Claes (SANER 2017) compared dependency-graph evolution and dependency issues in npm, CRAN and RubyGems. — [ORBi PDF](https://orbi.umons.ac.be/bitstream/20.500.12907/32067/1/SANER2017-DecanMensClaes-DepIssues.pdf)
- Decan & Mens, "What do package dependencies tell us about semantic versioning?" (IEEE TSE 47(6), 2019/2021, DOI 10.1109/TSE.2019.2918315). Version constraints range from permissive to restrictive and trade control against breaking-change risk. — [ORBi](https://orbi.umons.ac.be/handle/20.500.12907/40608)
- Gamage, Tiwari, Monperrus & Baudry, "The Design Space of Lockfiles Across Package Managers" (arXiv 2505.04834, 2025). Covers seven package managers plus 15 developer interviews. Lockfiles support integrity and reproducibility, but developers find them hard to maintain and interpret. — [arXiv 2505.04834](https://arxiv.org/abs/2505.04834v1)

### Inferences
- Claude Code plugins have ranges and tags but no lockfile. To set up reproducibly, PHP should pin exact versions (`=x.y.z` or `ref`/`sha`) for external dependencies and record the resolved versions from `claude plugin list` in the repo.

### Gaps
- No academic work was found specifically on agent-skill or LLM-plugin dependency management.
