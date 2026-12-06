# Code Signing Policy

Free code signing provided by [SignPath.io](https://about.signpath.io/), certificate by [SignPath Foundation](https://signpath.org/).

## Purpose

Shirube distributes official Windows installers (`Shirube-Setup-<version>-x64.exe`) built exclusively from this public GitHub repository so users can verify binary authenticity and install without SmartScreen warnings.

## Build & Release Provenance

- All signed Windows releases are compiled on **GitHub-hosted runners** by the public workflow [`.github/workflows/release.yml`](.github/workflows/release.yml).
- Signing is triggered only for tagged releases (`v*`) built from protected repository history.
- Every release publishes a SHA-256 manifest (`latest.json`) computed from the final signed release artifacts.

## Team Roles

- **Author & Maintainer (Committer / Reviewer / Approver):** Joelson S. Mendonça (`@Joelsonsmendonca`)
- Signing requests require verified GitHub Actions workflow provenance and maintainer approval according to SignPath Foundation policies.

## Privacy Policy

Shirube is **100% offline and local-first**:

- Zero telemetry, zero analytics, zero crash reporting, and zero advertising SDKs.
- No account or cloud connection is required; all study data is stored locally in SQLite on the user's device.
- Network requests occur **only** when the user explicitly triggers them (optional GitHub Releases update check, optional user-configured BYOK AI tutor, or optional user-initiated local peer-to-peer sync).
- The application never transfers personal data to the maintainer or third-party servers.

## Security & Revocation

If you suspect a compromised release or security issue, please report it immediately via [SECURITY.md](SECURITY.md) or GitHub Security Advisories on this repository.
