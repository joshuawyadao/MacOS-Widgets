# Plan

Make the notarized download a guided, per-user upgrade that retires the source refresh schedule and preserves compatible settings and widgets.

## Scope
- In: signed setup app with embedded signed payload, backup, checked replacement, selective appearance transfer, release build 22, verification and a shareable manual download.
- Out: changing widget kinds, editing macOS widget databases, bypassing privacy protections, automatic updates, sending messages or replacing an installed copy on the build machine.

## Action items
- [x] Inspect the original installer, refresh locks and LaunchAgent, shared preferences, app and widget signing, release checks, README and distribution guide.
- [ ] Add a native setup flow with identity checks, migration guidance, backup, staging, rollback and verification of the exact per-user scheduler before replacement.
- [ ] Carry over allowed appearance choices when readable and approved, protect existing choices and explain when WidgetKit or Calendar needs attention.
- [ ] Package, sign and notarize the universal installer and its app payload. Keep the previous release manifest and stable identifiers.
- [ ] Exercise isolated upgrade fixtures, scheduler failure, mismatches, preference validation, real Xcode settings and Scripts/verify-widgets.sh.
- [ ] Update README, Installation Guide, Paid-Distribution-Path and in-app release guidance for setup, recovery, privacy and manual updates.
- [ ] Build and verify the signed disk image, document outstanding real-Mac checks, save the branch and provide a download using GitHub Releases as allowed.

## Open questions
- None. Use the existing feature branch and release identity. Keep the recipient's data local and publish only the distributable artifact with concise setup instructions.
