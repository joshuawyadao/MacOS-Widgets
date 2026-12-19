# Working on Desktop Widgets

Maintainers · Reviewed December 18, 2026

Read the [overview and architecture](README.md#architecture), [status](docs/Status.md), [contributor guide](CONTRIBUTING.md) and the guide for the affected widget. Use the [design system](docs/Widget-Design-System.md) for visual work and the [decision log](docs/Decisions.md) for rationale.

## Scope and verification

- Confirm the working directory, current changes, branch, base and intended full commit before editing. Preserve unrelated work and linked checkouts. Work on a topic branch and use a PR to change main.
- Keep small tasks with the lead. Delegate independent questions using an exact revision, file scope and acceptance check. Give each implementer exclusive paths. Seek independent Apple-platform review for identity, permission, signing and refresh changes. Use available project skills where appropriate. Keep Git actions and final verification with the lead.
- Use synthetic data. Never disclose event details, personal coordinates, credentials, local signing configuration or private logs. Keep the sandbox, privacy strings, widget identifiers and existing configurations intact unless a reviewed change explicitly addresses them.
- Run `./Scripts/verify-widgets.sh` and apply the [review requirements](CONTRIBUTING.md#review-and-handoff). Only claim checks actually run. After a failed solution, diagnose it and retry at most once with a changed approach. Escalate unresolved work once with evidence and the remaining blocker. Missing access is a separate constraint.
- For handoff give the revision, decisions, checks, unresolved findings, attempts and next authorized action. A new chat must verify current evidence. Keep merges, distribution and rollback subject to explicit approval.

## Project learning reference

For `$project-catchup` and related explanations of Desktop Widgets:

- Read [the living learning reference](docs/Project-Catchup.md) and [the visual template](docs/Project-Catchup-Template.md) first. Follow the reference's link to the preserved context snapshot for prior discussion and evidence.
- Start with a short visual overview, then explain one topic at a time as the user asks. The user reports understanding the concepts already covered and may need terminology refreshers. Do not repeat the full beginner briefing or quiz the user unless asked.
- Treat historical notes as dated evidence. Verify current HEAD and local changes before making current-code claims; a matching source revision does not establish installed/deployed behavior or fresh passing tests.
- When asked to update the reference, append dated discussion/evidence and snapshot-history entries. Preserve prior snapshots and their full commit/date baselines. Separate historical observations, current code, local work, and hypothetical improvements.
- Do not infer personal contributions, independent authorship, mastery, measured performance, or impact. Record only established evidence and actual user-reported understanding.
- Reference maintenance authorizes documentation within the requested scope. Hypothetical improvements and future distribution or profiling ideas are not instructions to implement or publish them.
