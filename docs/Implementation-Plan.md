# Plan

Make it easy to verify a Desktop Widgets change and distinguish automated build results from signed, live acceptance.

## Scope
- In: Contributor and agent guidance, current status, architecture decisions, a local documentation check with synthetic tests and the existing verification paths.
- Out: App behavior, credentials, permissions, signing, installation, distribution, release approval and repository settings.

## Action items
- [x] Inspect the current guides, previous release plan, Swift tests, local gate and hosted CI requirements at main revision 67b77a4.
- [ ] Preserve the previous release plan. Link the current status, architecture, decisions, test scope and recovery evidence from README, AGENTS and CONTRIBUTING.
- [ ] Extend the PR checklist with verification evidence, documentation impact, independent review and outstanding manual gates.
- [ ] Validate tracked guide links, including decoded paths and anchors, without reading ignored files or following symlinks. Exercise failures with synthetic fixtures.
- [ ] Wire the guide check into Git checkouts and CI Verify. Preserve packaged source use and all existing native and archive checks.
- [ ] Run the documentation tests, the default unsigned verification script, whitespace and privacy checks. Report hosted, signed and recipient checks separately.
- [ ] Save the scoped topic branch for independent review. Leave merging and distribution to separate maintainer decisions.

## Open questions
- None
