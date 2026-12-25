# Security Policy

RaceRunner includes account authentication, cloud synchronization, GPS-based run tracking and local data storage. Please report suspected security problems responsibly.

## Versions

Reports are welcome for the current Android release (v1.0.0) and the current `main` branch, including its backend API. This is a personal development project; there is no guaranteed response or patch timeline.

## Reporting a vulnerability

Use GitHub's private vulnerability reporting feature:

[![Security advisories](https://img.shields.io/badge/Security%20Advisories-20262D?style=for-the-badge&logo=github&logoColor=C6F432)](https://github.com/Saurav-Pandit2005/RaceRunner/security/advisories)

1. Open the security advisories page using the button above.
2. Select **Report a vulnerability** and submit the details privately.
3. Include the affected version, component, reproduction steps, expected and observed behavior, and potential impact. Use a test account and redact sensitive information.

If the reporting option is unavailable, open a minimal issue asking the maintainer to enable a private reporting channel. Do not include vulnerability details, credentials, session tokens, personal information, or running history in public issues.

Please distinguish ordinary bugs from security vulnerabilities. Use the issue tracker for non-security issues.

[![Report an ordinary bug](https://img.shields.io/badge/Report%20an%20ordinary%20bug-20262D?style=for-the-badge&logo=github&logoColor=C6F432)](https://github.com/Saurav-Pandit2005/RaceRunner/issues)

## Responsible testing

- Test only systems and accounts you own or have permission to use.
- Do not access other users' information, attempt to disrupt the live service, or perform high-volume tests against the hosted API.
- Use your own local development environment for potentially disruptive tests.
- Allow the maintainer an opportunity to investigate before publishing details.

## Security design

The production Android release connects to the configured HTTPS API. The application stores session tokens using Flutter Secure Storage, and protected backend routes verify JWTs and scope account data to the authenticated user. Local caching enables offline use. The API includes input validation and rate limiting.

The Android release pipeline produces an unsigned artifact for local signing. The release signing key, database credentials, JWT secret and Android signing configuration are not intended to be committed to version control.

These measures reduce risk but are not a guarantee against vulnerabilities. Security reports and verified fixes help improve the project.
