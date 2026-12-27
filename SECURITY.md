# Security Policy

## Supported Versions

Only the latest release of **BhasaVyas** is actively supported with security updates.

| Version | Supported |
| :--- | :--- |
| Latest (`v3.x`) | Yes |
| Older versions | No |

## Reporting a Vulnerability

If you discover a security vulnerability in the BhasaVyas Android app, website (`https://bhasavyas.vercel.app/`), or CI/release pipeline:

1. **Do not open a public GitHub issue** with exploit details or sensitive information.
2. Report it privately via [GitHub Security Advisories](https://github.com/DhigveerrajuG/BhasaVyas/security/advisories/new) on `DhigveerrajuG/BhasaVyas`.
3. Include steps to reproduce, affected version, and potential impact.

## Security Guarantees & User Responsibilities

- **Local-only API key storage:** Your Google Gemini API key is stored locally using Android Keystore / `FlutterSecureStorage` and is never transmitted to any BhasaVyas server.
- **Official downloads only:** Only install APKs from `https://bhasavyas.vercel.app/` or official [GitHub Releases](https://github.com/DhigveerrajuG/BhasaVyas/releases). Verify SHA-256 checksums (`SHA256SUMS.txt`) attached to each release.
- **HTTPS-only:** Cleartext HTTP traffic is disabled in the Android app.
