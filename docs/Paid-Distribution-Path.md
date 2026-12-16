# Developer ID notarized disk image releases

Desktop Widgets supports direct download with manual updates. Recipients install an already built app; only the release provider needs Xcode and Apple Developer Program access. This workflow does not submit an App Store listing or TestFlight build, and does not install anything on the release machine.

## Account prerequisites

1. In Xcode Settings → Accounts, add the enrolled account and confirm the paid Team ID. Complete any Apple enrollment or agreement steps there.
2. In Manage Certificates, create or import a **Developer ID Application** certificate and its private key. An Apple Development or Apple Distribution certificate is not a substitute. Keep the private key in Keychain.
3. Create a Keychain notary profile locally, for example `xcrun notarytool store-credentials desktop-widgets-notary`, and answer its prompts. It uses the Apple account, Team ID and an app-specific password (or supported App Store Connect API credentials). Do not paste passwords or keys into chat, source files, command history or Git.
4. Confirm a valid signing identity is available with `security find-identity -v -p codesigning`. Use its complete Developer ID Application name in the release command.

The release command stops when the requested certificate is unavailable. Xcode/Keychain may ask the account owner to authorize signing. No credentials are bundled in the disk image.

## Decide which identity to preserve

Keep app ID, widget-extension ID, widget kinds, App Intent schemas, preference keys, signing team, and App Group stable between releases. A filename or marketing version change does not justify changing those identities.

The command requires exactly one mode:

- `--existing-app '/path/Desktop Widgets.app'`: inspect a signed installed/exported copy and preserve its app, extension and shared-settings identifiers after checking both signed teams and entitlements. This is the preferred first migration when that app uses the same team as the Developer ID certificate. The source app is only read.
- `--identities-file /path/previous.identities.plist`: reuse the nonsecret manifest written beside a successful prior release. Keep that manifest with the release records and reuse it for subsequent updates.
- `--new-install`: explicitly choose the repository defaults for a new installation: `com.joshuawyadao.DesktopWidgets`, `com.joshuawyadao.DesktopWidgets.Widgets` and `<TEAM>.com.joshuawyadao.desktop-widgets`. Do not use this mode to bypass a migration mismatch without first planning a fresh installation.

Personal Team installations can use different app, widget and group IDs. The release command refuses to reuse another team’s identity. The signed setup app detects this independently at installation and can hand off supported local appearance values with consent. It never adopts a different team’s entitlements or copies entire containers.

The existing `<TEAM>.<group>` macOS App Group format is supported without portal registration or a provisioning profile. Do not rename it merely to adopt a `group.` prefix. Any future additional restricted capabilities need their own provisioning review.

## Build the release

Before releasing, run `RELEASE_TEST_REAL_XCODEBUILD=1 Scripts/test-release-notarized-dmg.sh`. This exercises the mocked release/failure paths and asks Xcode to resolve the generated configuration for both targets without signing or uploading. CI runs this regression check too.

From the repository root, run the command with your actual Team ID, Keychain identity name and profile:

```sh
Scripts/release-notarized-dmg.sh \
  --team ABC123DE45 \
  --identity 'Developer ID Application: Your Name (ABC123DE45)' \
  --notary-profile desktop-widgets-notary \
  --existing-app '/path/to/existing/Desktop Widgets.app' \
  --output '/absolute/path/releases/Desktop-Widgets.dmg'
```

For a new installation replace `--existing-app ...` with `--new-install`. For future updates use `--identities-file ...` with the previous manifest. Increment `CURRENT_PROJECT_VERSION` for both production targets and set the same `MARKETING_VERSION` on both before making an update. The tool checks matching versions/builds, but choosing a newer version is the release provider’s responsibility.

`Config/DeveloperID.xcconfig` isolates release behavior from local development. The release command generates a temporary resolved xcconfig that includes the base release settings and then assigns the reviewed team, certificate fingerprint, app/extension/group identities, `developer-id` channel and empty helper paths. This ordering matters: an Xcode `-xcconfig` file overrides command-line build settings, so placing those identity values only on the command line can leave the archive without a team or silently use the defaults. The certificate fingerprint is also supplied to export signing. Personal Team development keeps its own setup and guidance.

The tool archives both CPU architectures, exports with Developer ID signing, validates the app and nested widget signatures, entitlements, identity, timestamp, hardened runtime, and matching versions, then notarizes and staples the app. It embeds a ZIP of the stapled app in **Install Desktop Widgets.app**, compiles the Swift installer for both architectures, signs it with hardened runtime, verifies it, then notarizes, staples and assesses it. A read-only DMG contains that installer and READ ME.txt. The image is signed, notarized, stapled and assessed separately. Only successful output is published alongside a nonsecret `.identities.plist` manifest. Never distribute a temporary or failed build as an approved release. If a release process is force-killed, its `<output>.release-lock` directory may remain; remove only that empty lock after confirming the original process has stopped, or choose a new output path. Failure diagnostics are saved beside the requested output when archive, export, or notarization fails.

A successful tool run is necessary but not sufficient for a release: the following acceptance checklist must also pass. No account upload or clean-Mac behavior is implied by unit tests or an unsigned archive.

## Recipient installation, migration and manual updates

See the [installation guide](../Installation%20Guide.md) for the recipient steps. Run `Scripts/test-guided-setup.sh` for isolated scheduler, identity, backup, rollback and preference-transfer tests. The installer is a separate, unsandboxed user process so it can manage the original per-user job. The signed companion and extension remain sandboxed. Setup does not run old helper scripts or request administrator rights.

1. Check the app and extension signatures, team, identifiers, group and versions. Reject multiple copies, unrecognized apps, links and release downgrades. Stage the embedded app in a private directory next to the destination and verify it before switching.
2. When identities differ, explain the WidgetKit limitation before proceeding. For recognized older groups, read only the matching group preferences file when permitted. Transfer only validated theme, coverage and per-widget overrides as local launch arguments. The app validates the values again and fills absent keys only. If access fails, the user can cancel or continue without importing. There is no transfer of widget placements, cities, Calendar permissions or cached content.
3. Acquire the original run and management locks. Back up the prior app as a ZIP under `~/Library/Application Support/Desktop Widgets/Backups`. Unload only `gui/<uid>/io.desktopwidgets.automatic-refresh`, remove only its recognized plist and verify both are absent. Ignore the old advisory status file. Stop if the scheduler cannot be verified.
4. Swap bundles atomically, check the result and reverse the swap if validation fails. The schedule stays off after retirement even if a later step fails. Setup launches the installed copy. Updates use the same manual flow without an updater service.

## Release acceptance checklist

- [ ] Signing identity and Team ID match the intended release; app and widget share the expected App Group, sandbox and Calendar entitlements, with outgoing network allowed for Weather.
- [ ] Both binaries include arm64 and x86_64; deployment target remains macOS 14; app/extension versions and build numbers match.
- [ ] Notary service accepts the app, installer and image, stapler validates all three tickets, and signature/Gatekeeper checks pass.
- [ ] Download the final image through the real delivery channel on a clean Mac/user account without Xcode or developer credentials. Run Install Desktop Widgets, confirm the normal first-open prompt, verify the installed app opens and eject the image.
- [ ] All four widgets appear in Edit Widgets without development registration scripts. Place each; verify theme changes reach them.
- [ ] Calendar denied, granted and revoked states work; Weather city search, offline state and attribution work; Battery handles unavailable hardware cleanly.
- [ ] Test replacing a previous release: settings and placed widgets survive when identities match. Test the previous source-installer migration with its schedule initially enabled, confirm setup retires it; verify no duplicate gallery entries or renewal prompts.
- [ ] Test on the recipient’s macOS version and architecture. Record which machines were actually tested; a universal archive alone does not verify every supported OS.

## References

- [Apple: Notarizing macOS software before distribution](https://developer.apple.com/documentation/security/notarizing-macos-software-before-distribution)
- [Apple: Customizing the notarization workflow](https://developer.apple.com/documentation/security/customizing-the-notarization-workflow)
- [Apple: Accessing app group containers in your existing macOS app](https://developer.apple.com/documentation/xcode/accessing-app-group-containers)

## Verification record

### 2026-11-09 — first notarized release

Version **1.0.0 (21)** was archived and exported with Developer ID signing using the installed app’s existing identifiers. Both Apple submissions were **Accepted**, with no issues in their notarization logs:

- App: `09cacb3a-553b-4c29-9ad8-6668f6877195`.
- Disk image: `16a3dfd2-c5da-4146-a696-6c439ca596a0`.
- Artifact: `Desktop-Widgets-1.0.0-21.dmg`, 4,837,252 bytes.
- SHA-256: `715dd385f029f940ef30c54c27ee1efc8fe4355e91d6f1779f1df2f6ed79b26f`.

Read-only inspection of the final image passed image-integrity and strict signature checks, Gatekeeper assessments of the app and image, validation of both stapled tickets, app/extension Team and shared-group consistency, sandbox/Calendar/network entitlements, hardened runtime, timestamps, matching versions, and both arm64/x86_64 slices with macOS 14 minimum. The image contains the app, Applications shortcut and recipient instructions. Source-installer paths are blank in the release. The installed app and shared data were not replaced, launched, or modified by this release workflow.

The first signed archive exposed that `-xcconfig` values override command-line settings; the release script now generates a resolved configuration and regression tests check actual Xcode settings for both targets. Mocked release success/failure and identity-preservation tests also passed.

**Still pending:** installation through the real delivery channel on a clean Mac, live widget discovery/theme/permissions checks, and replacement of an older installed release. Notarization and read-only validation do not establish those runtime outcomes. Keep their acceptance checklist entries open until tested.

### 2026-12-16 — guided setup, 1.0.0 (22)

Build 22 reuses the build 21 identity manifest. Apple accepted the app (`a6703c77-a046-4654-98a8-9699e63ea77f`), setup (`f8bb3fbe-1b50-43f6-96d6-d34783654d48`) and final disk image (`8a892bc4-160f-4a9c-97a1-8803ec17eaf0`). The first mounted image had owner-only installer permissions. The final image was repackaged with readable resources and executable directories and binaries for other accounts, then signed, notarized and stapled again. Keep the release workspace private and apply those modes only to distributable content.

- `Desktop-Widgets.dmg` is 4,996,007 bytes. SHA-256 `9f24b64e07df084238b47b55e3b4cbe3262026c43fc4ddeb8f3875679476f8fb`.
- All 133 macOS tests, setup fixtures, shell tests, real Xcode settings, Release build and metadata checks passed. The mounted image passed integrity checks. Gatekeeper, signatures and stapled tickets passed for all three items.
- An isolated test used the installer’s actual payload and replacement code with a copy of a signed source build 21. Its backup extracted and verified, the identity matched and the upgraded build 22 verified. The real user installation was untouched. Scheduler failures and appearance imports were exercised with fixtures.
- The full interactive flow, real cross-team permission prompts, placed widgets and recipient Mac remain unverified. Keep the corresponding acceptance checks open.
