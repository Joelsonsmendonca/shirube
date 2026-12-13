# Windows Code Signing Status

Windows installers are currently published unsigned. Repository configuration has no active `SIGNPATH_ENABLED` variable, so the optional SignPath workflow steps are skipped and the workflow publishes the unsigned installer.

Release workflows publish SHA-256 hashes for downloadable artifacts in `latest.json`. These checksums can detect a damaged download; they are not a cryptographic publisher signature.

Do not describe a Windows installer as signed unless a release has been signed and its signature has been verified.

## Optional SignPath workflow

`.github/workflows/release.yml` contains conditional SignPath steps. They run only when `SIGNPATH_ENABLED` is set to `true` and the required SignPath secrets and project configuration exist. This integration is not currently enabled.

## Reporting a security issue

Report vulnerabilities through [SECURITY.md](SECURITY.md) or GitHub Security Advisories for this repository.
