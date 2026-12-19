# Desktop Widgets status

Maintainers · Reviewed December 18, 2026 · [Overview](../README.md) · [Decision log](Decisions.md)

## Current scope

The companion app and its WidgetKit extension provide Time & Date, Weather, Battery and Calendar in small, medium and large sizes. The [architecture map](../README.md#architecture) shows where data crosses process boundaries. Use the [design system](Widget-Design-System.md) for presentation changes.

Two distribution paths have different requirements. The [Personal Team installer](Personal-Team-Installation.md) builds locally. The [Developer ID path](Paid-Distribution-Path.md) produces a signed disk image for manual updates. Check the actual artifact and installation path before advising an upgrade.

## Evidence and next decision

| Question | Evidence and limits |
| --- | --- |
| Does a revision build? | Run [local verification](../README.md#verification) and inspect [CI Verify](https://github.com/joshuawyadao/MacOS-Widgets/actions/workflows/ci.yml) for that revision. Record the commit and the result. A passing build covers unsigned targets. |
| Has a disk image been notarized? | The [verification record](Paid-Distribution-Path.md#verification-record) documents the first image and its checks. A later commit needs its own evidence. |
| Can a recipient install or upgrade? | Clean installation, discovery, live permissions, theme propagation and upgrade retention still need [recipient acceptance](Paid-Distribution-Path.md#release-acceptance-checklist). Preserve existing settings and widgets. Assess a team change separately. |
| What comes next? | Before recommending distribution, verify a specific candidate on a clean Mac and a compatible upgrade. Record the tested OS, architecture, version and remaining exceptions without personal data. |

## Maintaining this record

Update this page when capabilities, risks or acceptance evidence change. Keep per-commit results in the PR or a dated verification record. On a handoff, provide the revision, observed behavior, checks run, skipped checks, next owner and any decision needed. Verify current source before relying on [historical learning notes](Project-Catchup.md). Keep older evidence dated and linked.

For a regression, identify the last working revision and the affected installation channel. Prepare a focused fix or revert and repeat the relevant checks. For an installed release, follow the [manual update and recovery guidance](Paid-Distribution-Path.md#recipient-installation-migration-and-manual-updates) and verify compatible identity first. Get maintainer approval before rollback or distribution.
