# Project Context Template

This file is the canonical template for `.claude/project/project-context.md`.
`/init` Step 4b fills the token slots below with real values collected and
detected during setup. No placeholder tokens (`<...>`) may remain in the
generated file — every slot must be replaced with an actual value.

---

## Template

```markdown
# Project Context

| Token            | Value                |
| ---------------- | -------------------- |
| Project name     | <project name>       |
| Jira project key | <KEY>                |
| Jira site        | <site>               |
| Base branch      | <base branch>        |
| Package manager  | <pm>                 |
| Typecheck / Test | <typecheck> / <test> |

## Detected stack

| Signal           | Detected value       |
| ---------------- | -------------------- |
| Primary language | <DETECTED_LANG>      |
| Framework(s)     | <DETECTED_FRAMEWORK> |
| Package manager  | <DETECTED_PM>        |
| Test runner      | <DETECTED_TEST>      |

## Workspace → agent

| Path | Owner |
| ---- | ----- |

<one row per active agent: its owned path → the agent>

## Tooling

| Typecheck | `<typecheck cmd>` |
| Test | `<test cmd>` |
| UI library | `<shared component package path>` |
| Design check | `<design-check cmd>` |
| Design check (scoped) | `<scoped-design-check cmd>` |
| Gate parallel design check | `on` |

## Design
<!-- OPTIONAL section for repos with a UI. Delete the whole section when there is no design workflow; /sdlc:design --draft|--plan|--final needs the rows marked required. -->

| Token | Value |
| ----- | ----- |
| Pattern vocabulary | `<pattern-vocabulary-path>` |
| Bundle inventory | `<bundle-inventory-path>` |
| Bundle global | `<bundle-global>` |
| Bundle entry | `<bundle-entry-path>` |
| Wireframe targets | `<web | phone | web, phone>` |
| Final page prefix | `<final-page-prefix>` |
| Component review | `<component-review-cmd>` |
| Library label | `<library-label>` |
| Design canvas | `<design-canvas>` |
| Publish recipe | `<publish-recipe-path>` |
| Designer model draft | `<model>` |
| Designer model plan | `<model>` |
| Designer model final | `<model>` |

## Memory

| Token                   | Value                       |
| ----------------------- | --------------------------- |
| Review retention window | `<review-retention-window>` |

## Triage

| Token                                           | Value         |
| ----------------------------------------------- | ------------- |
| Lightweight threshold (story points, inclusive) | `<threshold>` |
| Plan step                                       | `<plan-step>` |

## Story sizing

| Token          | Value              |
| -------------- | ------------------ |
| Max story size | `<max-story-size>` |
<!-- OPTIONAL: delete this row for no floor. -->
| Min story size | `<min-story-size>` |

## Code Review

| Token        | Value            |
| ------------ | ---------------- |
| Review agent | `<review-agent>` |
| Review mode  | `<review-mode>`  |
| Review gate  | `<review-gate>`  |
<!-- OPTIONAL: delete this row to keep the QA reviewer on opus. -->
| Reviewer model threshold (story points, inclusive) | `<reviewer-model-threshold>` |

## Pipeline

| Token                | Value                    |
| -------------------- | ------------------------ |
| Pipeline done status | `<pipeline-done-status>` |
```

---

## Fill rules

- **Omit blank rows** — if the user left Typecheck or Test blank, omit those
  rows from `## Tooling` rather than writing an empty backtick pair.
- **Typecheck (affected) / Test (affected)** — optional rows (not in the table above) for a repo
  whose build tool can run only what a diff touches (e.g. `pnpm exec nx affected -t test
  --base=<BASE_SHA>`). Keep `<BASE_SHA>` literal: the QA gate fills it with the story's base and
  runs the row in place of `Typecheck` / `Test` (`refs/qa-gate-runner.md`). Absent = the full command.
  `/sdlc:init` pre-fills them for Nx and Turborepo repos (`scripts/affected-rows.sh`), after one
  confirmation. "Affected" follows the build tool's project graph, so a shared input such as a
  contracts or config package can make most projects affected: the row is a ceiling on scope, not a
  guarantee of a short run.
- **SDLC parallel fixes** — optional `## Tooling` row, `enabled` | `disabled`; absent = `disabled`.
  `enabled` lets a QA fix round run domain agents with disjoint findings side by side in their own
  worktrees (`refs/parallel-fixes.md`). Turn it on only when the repo's tests are isolated per
  worktree (own database name, own ports): the plugin cannot see a shared database or port.
- **UI library** — the shared component package other workspaces import (e.g.
  `packages/ui/`); omit the row when there is none. `/design` inventories
  components against it (`refs/ui-components.md`).
- **Design check** — optional command that renders each design board and the screen that builds
  it and fails on any unaccepted difference (e.g. `pnpm exec nx affected -t fidelity`); omit the
  row when there is none. Row absent or empty = the design-fidelity gate is off and every
  pipeline step behaves as it did before (`refs/design-references.md` Design check). The check is
  not a Quality Gate command: only the QA gate's design step runs it. An optional `Design check
  report` row (not in the table above; add it only when the path differs) names the report file, default `.tmp/design-check/report.txt`
  (`/init` git-ignores `.tmp/`); a custom path MUST be git-ignored too, or the gate's stray-file check stops on it. The command must write that report on every run, even when nothing is
  affected, from one non-cached aggregate step covering every board (e.g. Nx `cache: false`), or the
  verifier reads a stale or missing report. Line format: `refs/design-references.md` Design check.
- **Design check (scoped)** — optional command that checks only the story's boards (it takes the story's
  Design row board paths; how the list is passed is the repo's); omit the row when there is none.
  Set = domain agents iterate with it and never run `Design check`; only the QA gate runs the full
  row. Absent = agents run `Design check` as before. Its report goes to the same path with line 1
  `design-check: partial ...`; `partial` is never a pass (`refs/design-references.md` Design check (scoped)).
- **Gate parallel design check** — optional, `on` or `off`, default `on` (row absent = `on`). `on`: the QA
  gate runs `Design check` at the same time as the test command, each to its own log. `off`: the
  design check runs after the tests, one at a time. Set `off` when the two contend for a port, a
  database or CPU. Read by `${CLAUDE_PLUGIN_ROOT}/scripts/gate-parallel-design.sh`; any other value
  leaves the serial order. `/init` does not ask for it.
- **Design** — all rows optional unless a mode needs them; omit any blank row, and the whole section when the repo has no design workflow. `/init` never asks for them; a repo adds the section once its design system exists.
  - `Pattern vocabulary` (required by every mode) — path to the file of fixed pattern names, each naming its template or component. `Bundle inventory` (plan, final) — folder with one entry per component the design bundle exports; the plan's "exists in the bundle" test greps it, never reads source. `Bundle global` (plan, final) — the global name the bundle exposes in the browser (e.g. `window.<Name>`); boards mount `<Global>.<Component>`. `Bundle entry` (optional, plan) — the file the bundle is built from; with it, the plan's control audit (`scripts/library-exports.sh`) tells a part the bundle exports without an inventory entry from a library export the bundle lacks. Without it, every library export with no inventory entry is listed as not exported, and the designer confirms against the bundle.
  - `Wireframe targets` (draft) — which frames `--draft` draws: `web` (browser-frame boards; the default when the row is absent), `phone` (device-frame boards only), or `web, phone` (every screen of the journey, empty and error states included, also gets a phone board; no web-only screens). Draft boards are written to the session temp dir, never the repo. `Final page prefix` (final) — the prefix of final board files.
  - The `Pattern vocabulary` file may carry an optional `Wireframe` column naming the kit classes or snippet that draw each pattern in a wireframe (`refs/wireframe-kit/README.md`); a row without one is drawn as a plain `.sk` box tagged with the pattern name.
  - `Component review` — the command that serves the library's variant stories for the explore step (e.g. a Storybook run). `Library label` — the Jira label of library stories, default `Library`; set `UI-Components` to ride the existing hard block (`refs/ui-components.md`).
  - `Design canvas` (id or URL) and `Publish recipe` (path of the doc that says how to publish a board there) — optional; both unset = nothing is published and the commands hand back file paths.
  - `Designer model draft|plan|final` — a model alias or id; defaults opus, sonnet, sonnet (`scripts/resolve-designer-model.sh`).
- **Omit none-detected stack rows** — in `## Detected stack`, omit any row
  whose detected value is empty or `none`. Do not write `none` into the file.
- **Package manager appears twice** — once in the top table (user-confirmed
  choice) and once in `## Detected stack` (what was auto-detected). If the
  user changed the detected value, the top table reflects the confirmed choice;
  `## Detected stack` reflects what was auto-detected.
- **Workspace → agent rows** — write one row per active domain agent, mapping
  its confirmed owned path(s) to the agent name.
- **Code Review** — `<review-agent>` and `<review-mode>` come from the `/init`
  Step 3 _Review agent_ and _Review trigger_ pickers. Substitute the chosen values;
  when the values were not collected (e.g. the re-init merge path that skips Step 3),
  fall back to the picker defaults `Review agent = claude-inline` and
  `Review mode = on-update`. `claude-inline` is the default because it works on ANY
  repo with no external setup: the `/loop` runs `/code-review` in-session, so the
  review-fix cycle never silently no-ops on a repo that has not enabled GitHub Copilot
  code review. `github-copilot` is chosen only when the repo has Copilot code review
  enabled and prefers the bot to drive the loop. `claude-superpowers` is a second
  in-session option: the `/loop` runs the superpowers `requesting-code-review` skill
  (a focused reviewer subagent) instead of native `/code-review`, cutting per-review
  token cost while keeping the same review → fix → re-review cycle. `Review agent`
  accepts `claude-inline` / `github-copilot` / `claude-superpowers`; `Review mode`
  accepts `none` / `on-create` / `on-update`.
  > Note this `/init`-written default is distinct from the runtime FALLBACK: when
  > the `Review agent` token is **absent or unrecognised**, the loop falls back to
  > `github-copilot` (with a warning) for back-compatibility with older
  > project-context files. `/init` writes `claude-inline` **explicitly**, so new
  > repos get the in-session reviewer; pre-existing repos without the token keep
  > the historical Copilot behaviour.
- **Reviewer model threshold** — OPTIONAL. Integer story points; a non-Bug story at or under it gets a
  `sonnet` first-round QA reviewer, everything else `opus`. Omit the row (the default) to keep `opus`
  always. Substitute the `/init` answer, or delete the row when left unset.
- **Max story size / Min story size** — each one of 1, 2, 3, 5, 8, 13, min <= max. `Max story size` is
  the split ceiling (default `8`). `Min story size` is a soft floor: the scrum master merges a smaller
  slice into a qualifying neighbour, never inflating an estimate; delete the row for no floor (the
  default). Read by `${CLAUDE_PLUGIN_ROOT}/scripts/story-sizing.sh`; rules in
  `${CLAUDE_PLUGIN_ROOT}/refs/story-sizing.md`. `/init` asks for both (Step 3c) and writes the section.
- **Review retention window** — default `6 months` when the founder does not request otherwise.
  Accepted formats are **exactly** `<n> months` (wall-clock age) or `<n> stories` (activity-based —
  preferred for low-activity repos, where wall-clock decay would expire still-relevant rules
  between infrequent commits) — no other grammar. Consumed by
  `${CLAUDE_PLUGIN_ROOT}/refs/memory-maintenance.md`'s decay/demotion and review-file GC ops.
- **Review gate** — OPTIONAL. A comma-separated subset of `spec,plan,impl`; only
  `impl` is read (NA-104) — `spec`/`plan` are ignored entirely, both for the
  review-fix loop and the PR-creation-time reviewer request (`raise-pr.sh`
  unconditionally skips that request for those two phases regardless of this
  token), so listing them here has no effect. The only value that changes
  anything is one that **excludes** `impl` (e.g. `Review gate | spec`) — **read
  this before writing it:** excluding `impl` downgrades it to
  `REVIEW_MODE=none`, which skips the review-fix loop's wait entirely,
  including its checks-green requirement, so under `Full Auto` the impl PR
  **auto-merges unreviewed and without waiting for CI**. The impl PR's
  `@copilot` request is itself unconditional (raised by the Principal Engineer
  playbook, never through `raise-pr.sh`) and is NOT suppressed either — it
  sits unaddressed on a PR that already merged. A real per-repo config trap,
  not a skip.
  **OMIT the row entirely when not gating** — an omitted/empty gate means `impl`
  reviews, the default and back-compatible behaviour.
- **Plan step** — `on` adds a tech-lead plan between the approved spec and implementation on the
  full path (`/plan`, committed to the story branch); `off` (the default) implements straight from
  the spec's `## Implementation tasks`. **Omit the row unless the founder asks for `on`** — omitted
  or any other value is `off`.
- **Pipeline done status** — the consuming project's terminal/Done status, exactly
  as it appears in that project's issue tracker workflow (e.g. `Done`, `Closed`,
  `Resolved`) — substitute the real status name; never leave the `<pipeline-done-status>`
  placeholder in the generated file. This is the single token every done-status
  reader in the plugin resolves against (e.g. the epic loop's idempotent-skip check
  and the Full-Auto auto-merge-then-transition hook) — do not invent a second
  terminal-status token elsewhere.
