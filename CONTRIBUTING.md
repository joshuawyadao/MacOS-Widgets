# Contributing

Thanks for taking the time to improve macOS Widgets.

## Code of conduct

By participating, you agree to follow the [Contributor Covenant Code of
Conduct](CODE_OF_CONDUCT.md). Report conduct concerns privately using the email
channel in that policy; do not post reports or sensitive personal details in a
public issue.

## Before opening a change

1. Search existing issues and pull requests to avoid duplicate work.
2. Open an issue first for changes that alter widget identity, configuration compatibility, permissions, privacy behavior, or external data sources.
3. Keep pull requests focused on one coherent outcome.

## Development workflow

1. Fork the repository and create a descriptive branch from `main`.
2. Follow the free Personal Team setup in [README.md](README.md#build-locally) for signed local widget testing.
3. Add or update focused tests when behavior changes.
4. Run the complete verification gate:

   ```sh
   ./Scripts/verify-widgets.sh
   ```

5. Describe the user-visible behavior, privacy implications, verification performed, and any manual macOS acceptance checks in the pull request.

Do not commit Apple Team IDs, certificates, provisioning profiles, API credentials, personal calendar data, location history, or machine-specific Xcode state. The repository's ignored local configuration is the only appropriate place for account-specific signing values.

## Checking the guides

Run these commands at the root of a Git checkout with Python 3.9 or later. Stage new public files individually after reviewing them. The checker uses the Git index for membership and the working tree for content.

```sh
python3 -IB Scripts/test-check-docs.py
python3 -IB Scripts/check-docs.py
```

The scripts check required guides, local inline links, images and simple Markdown headings. Inline code contributes text to heading anchors. The link check skips examples in code and online destinations. Reviewers still check factual accuracy. The source installer can run without Git metadata, so its verification omits this contributor-only step.

## Review and handoff

1. Describe the change, risks and affected guides. Update relevant docs and [current status](docs/Status.md) in the same PR or explain why no update is needed. Record consequential choices in the [decision log](docs/Decisions.md).
2. Add focused regression tests for fixes. For configuration or presentation changes, test existing instances, defaults, accessibility and affected widget families. Check live permissions, installation and upgrades on a Mac when the change depends on them. Use synthetic fixtures in automation.
3. Run the complete local gate. Verify **CI Verify** on the current ready PR, even for docs. Drafts skip the hosted job. Obtain independent implementation, design and coverage review. If hosted review is unavailable, record the local assessment as provisional and reconcile findings with the final hosted review before merging. Resolve blocking findings and conversations and recheck fixes after the last change.
4. Identify any recovery steps and remaining manual acceptance work. Complete checks needed for stability before requesting explicit maintainer approval. Squash through the PR. A merge starts verification on main. Signing, distribution and rollback each require a separate decision.

When reviewing dependencies, include the pinned Actions and Xcode toolchain. Check compatibility and the affected gates before upgrading. Record exceptions and a follow-up owner.

## Design constraints

- Preserve established widget identities and configuration defaults unless a deliberate migration is documented.
- Keep Calendar event text out of widget models and presentation.
- Prefer system frameworks and keyless or privacy-conscious data sources.
- Maintain App Sandbox and least-privilege entitlements.
- Treat accessibility labels, locale behavior, and all three widget families as part of the feature contract.

Report vulnerabilities using [SECURITY.md](SECURITY.md). Never publish exploit
or sensitive details; if GitHub private vulnerability reporting is unavailable,
a sanitized public issue may request a private contact channel. Security reports
and conduct reports use separate workflows, so follow the policy that matches
the concern.
