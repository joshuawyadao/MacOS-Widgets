# Plan

Make it easy to verify a Desktop Widgets change and distinguish automated build results from signed, live acceptance.

## Scope
- In: Contributor and agent guidance, current status, architecture decisions, a local documentation check with synthetic tests and the existing verification paths.
- Out: App behavior, credentials, permissions, signing, installation, distribution, release approval and repository settings.

## Action items
- [x] Inspect the current guides, previous release plan, Swift tests, local gate and hosted CI requirements at main revision 67b77a4.
- [x] Preserve the previous release plan. Link the current status, architecture, decisions, test scope and recovery evidence from README, AGENTS and CONTRIBUTING.
- [x] Extend the PR checklist with verification evidence, documentation impact, independent review and outstanding manual gates.
- [x] Validate tracked guide links, including decoded paths and anchors, without reading ignored files or following symlinks. Exercise failures with synthetic fixtures.
- [x] Wire the guide check into Git checkouts and CI Verify. Preserve packaged source use and all existing native and archive checks.
- [x] Run the documentation tests, the default unsigned verification script, whitespace and privacy checks. Report hosted, signed and recipient checks separately.
- [x] Save the scoped topic branch for independent review. Leave merging and distribution to separate maintainer decisions.
- [x] Reproduce the PR #20 heading issue in a synthetic guide with a linked command name and a code example that looks like a link.
- [x] Preserve inline code text in heading anchors while excluding examples from link checks. Clarify the distinction in CONTRIBUTING.
- [x] Check valid and missing fragments and rerun the guide suite and unsigned verifier. Require fresh CI and review on the resulting commit.

## Open questions
- None
