# Security Policy

## Supported Versions

Security fixes are released on the latest minor version of Shirube (`v0.3.x`).

## Reporting a Vulnerability

Please report security vulnerabilities privately using **GitHub Security Advisories** ("Report a vulnerability" under the Security tab of `Joelsonsmendonca/shirube`).

Do not open public issues for undisclosed vulnerabilities. We aim to acknowledge reports within 72 hours.

## Binary Integrity & Code Signing

- Every GitHub Release includes a `latest.json` manifest with SHA-256 checksums for all native installers.
- Android APKs are signed with one persistent release keystore managed in GitHub Actions secrets.
- Windows installers are currently unsigned. Release SHA-256 hashes are checksums, not publisher signatures; verify that downloads come from this repository's official Releases page.
