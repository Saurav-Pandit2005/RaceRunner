# RaceRunner Privacy Information

**Version:** 1.0.0  
**Last updated:** December 25, 2026

RaceRunner is an Android running and performance tracking application maintained by Saurav Pandit. This document describes the app's observed data handling and user controls for the initial release.

## Information processed by the app

| Information | Purpose and storage |
| --- | --- |
| Name, email address and account credentials | Create or authenticate an account. Credentials are sent to the configured authentication server; the backend uses password hashing. |
| Optional profile details | Name, age, height, weight and selected profile picture customize the profile. Signed-in profile details are cached locally and synchronized with the backend. |
| Precise location during an active run | Calculate distance and speed. The run-summary data sent to the backend contains the session identifier, date, distance, target distance and duration, rather than a GPS route or list of coordinates. |
| Run summaries | Show history and performance statistics. Guest history remains local; signed-in summaries are cached per account and synchronized when the server is reachable. |
| Running preferences | Default distance and units can sync to the signed-in account. Screen-awake and background-tracking settings are local device preferences. |
| Authentication session | Session tokens are stored locally using Flutter Secure Storage to restore a signed-in session. |

## Location and background tracking

Location permission is used while tracking a run. When enabled and supported by Android permissions and battery settings, active run tracking may continue when the app is in the background. The tracking subscription is stopped when a run finishes. Users can change location permissions and the background-tracking preference.

## Profile pictures

Selecting a photo is optional. The app uses the system image picker, resizes the selected image and re-encodes it without its original image metadata. Signed-in avatars are synchronized to the account database. Guest avatars remain on the device. A profile picture can be replaced or removed through the Profile screen.

## Cloud services and local data

The distributed release uses a Node.js / Express API hosted on Render and a MongoDB Atlas database. These services process the account, profile and run-summary data needed for cloud functionality. Their infrastructure may process connection information and service logs.

The app keeps account-specific local caches and queues pending account changes when offline. Guest profile, photo and run data remain local. Signing out removes the local authentication session, but should not be treated as deletion of all cached or cloud account information.

## Data controls

- **Guest mode:** Use run tracking without registering an account.
- **Location permissions:** Control access through Android settings.
- **Edit profile:** Change profile details and replace or remove your selected picture.
- **History:** Delete individual runs or clear the runs currently known on the device. For signed-in users, deletions synchronize when the server is reachable. Clearing history does not necessarily remove unseen or newly created runs on another device.
- **PDF export:** Share a copy of your history with an app you choose. Exported files and copies held by recipients are outside RaceRunner's control.
- **Account data:** Version 1.0.0 does not expose a complete in-app account-deletion control. History clearing is not equivalent to deleting your account.

Cloud account data may remain stored until removed through the applicable account or data management process. This initial release does not specify a fixed retention schedule for all hosting logs, database records or backups.

## Questions and data requests

Use the RaceRunner repository to request a private contact channel from the maintainer for privacy questions or account-data requests. Do not post your account email, credentials, tokens, precise location or personal running history in public issues.

[![RaceRunner repository](https://img.shields.io/badge/RaceRunner%20Repository-20262D?style=for-the-badge&logo=github&logoColor=C6F432)](https://github.com/Saurav-Pandit2005/RaceRunner)

Security concerns should be reported using the Security Policy.

[![Security Policy](https://img.shields.io/badge/Security%20Policy-20262D?style=for-the-badge&logo=github&logoColor=C6F432)](SECURITY.md)

This document may be updated as features, data handling practices and support processes evolve.
