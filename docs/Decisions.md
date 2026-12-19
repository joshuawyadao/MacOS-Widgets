# Engineering decisions

Maintainers · Reviewed December 18, 2026 · [Current status](Status.md) · [Architecture](../README.md#architecture)

Keep entries newest first. Record the problem, decision, alternatives, trade-off, evidence and reason to revisit. Retain superseded entries and link the replacement in both directions. Dates below record review of existing behavior. Original decision dates and deliberations are unknown where undocumented.

## D-002 Separate build verification from distribution

**Active · December 18, 2026.** Contributors need repeatable checks without an Apple signing identity. Run the [unsigned verification gate](../Scripts/verify-widgets.sh) locally and keep the [hosted archive check](../.github/workflows/ci.yml) independent of publishing. Use the [release checklist](Paid-Distribution-Path.md#release-acceptance-checklist) for a specific signed candidate.

Requiring distribution credentials for every PR would restrict participation. A successful build alone cannot prove Gatekeeper behavior, widget discovery or upgrade retention. Revisit the split if the signing model, supported update channels or CI trust boundary changes. The [earlier release verification plan](Release-Verification-Plan.md) records the preceding work.

## D-001 Keep calendar text out of widget presentation

**Active · December 18, 2026.** Widgets appear on a visible desktop. The [Calendar design](Calendar-Widget.md#event-indicators-next-event-timing-and-permission) reduces event data to indicators and optional timing. Richer titles could identify a meeting but would expose private information. Keep permission denial and unavailable data distinguishable from an empty schedule.

Use [Calendar behavior tests](../DesktopWidgetsTests/CalendarWidgetTests.swift) and [rendering fixtures](../DesktopWidgetsTests/WidgetRenderingSmokeTests.swift) with invented data. Revisit through an explicit privacy review if the fields, storage boundary or permission model change.
