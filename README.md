<div align="center">

<img src="assets/branding/racerunner_icon.png" alt="RaceRunner logo" width="110" />

# RaceRunner

**Every run starts here.**

A GPS-based Android running tracker for setting distance goals, measuring performance, and keeping your progress in one place.

[![Download APK](https://img.shields.io/badge/Download%20APK-v1.0.0-C6F432?style=for-the-badge&logo=android&logoColor=0D0F12)](https://github.com/Saurav-Pandit2005/RaceRunner/releases/download/v1.0.0/RaceRunner-v1.0.0.apk)

[![Releases](https://img.shields.io/badge/Releases-20262D?style=for-the-badge&logo=github&logoColor=C6F432)](https://github.com/Saurav-Pandit2005/RaceRunner/releases)
[![Report an issue](https://img.shields.io/badge/Report%20an%20issue-20262D?style=for-the-badge&logo=github&logoColor=C6F432)](https://github.com/Saurav-Pandit2005/RaceRunner/issues)
[![API health](https://img.shields.io/badge/API%20health-20262D?style=for-the-badge&logo=render&logoColor=C6F432)](https://racerunner-api.onrender.com/api/health)

![Flutter](https://img.shields.io/badge/Flutter-02569B?logo=flutter&logoColor=white)
![Dart](https://img.shields.io/badge/Dart-0175C2?logo=dart&logoColor=white)
![Node.js](https://img.shields.io/badge/Node.js-339933?logo=nodedotjs&logoColor=white)
![Express.js](https://img.shields.io/badge/Express.js-202020?logo=express&logoColor=white)
![MongoDB](https://img.shields.io/badge/MongoDB-47A248?logo=mongodb&logoColor=white)
![Render](https://img.shields.io/badge/Render-000000?logo=render&logoColor=white)
![GitHub Actions](https://img.shields.io/badge/GitHub%20Actions-2088FF?logo=githubactions&logoColor=white)

</div>

## Overview

RaceRunner combines real-time GPS tracking, goal-based running, performance statistics, and account-specific history in a native Android experience. Set a distance, start a run, and track progress until the goal is reached. Completed and voluntarily stopped runs are distinguished in the run summary.

The Flutter application communicates with a REST API deployed on Render, backed by MongoDB Atlas. A local-first storage strategy supports guest usage and queues account changes for synchronization when a connection is available.

## Features

| Feature | Description |
| --- | --- |
| Live GPS tracking | Measure distance, elapsed time, speed, pace, and goal progress. |
| Distance goals | Choose 400 m, 800 m, 1 km, 3 km, 5 km, or enter a custom distance. |
| Run controls | Pause, resume, stop manually, or finish automatically when the target is reached. |
| Running history | Review previous runs, goal achievement, duration, and pace. |
| Performance dashboard | View total distance, total runs, total time, and average pace. |
| Accounts & guest mode | Register, sign in, sign out, or use the application without an account. |
| Cloud synchronization | Keep account history and profile information synchronized, with local caching and queued changes. |
| Personalization | Choose a profile picture, default goal, kilometers or miles, and tracking preferences. |
| Background tracking | Continue active run tracking when supported by device permissions and battery settings. |
| PDF export | Generate a formatted running performance report with summary statistics and session history. |

<!--
SCREENSHOTS: Add the final phone screenshots to docs/screenshots/ first, then
remove this comment and enable the following section. Use a demo account or
redact personal information before committing any screenshot.

## App Screenshots

<div align="center">
  <img src="docs/screenshots/welcome.png" width="23%" alt="Welcome screen" />
  <img src="docs/screenshots/home.png" width="23%" alt="Home dashboard" />
  <img src="docs/screenshots/target.png" width="23%" alt="Distance selection" />
  <img src="docs/screenshots/running.png" width="23%" alt="Live run tracking" />
</div>

<div align="center">
  <img src="docs/screenshots/result.png" width="23%" alt="Run summary" />
  <img src="docs/screenshots/history.png" width="23%" alt="Running history" />
  <img src="docs/screenshots/profile.png" width="23%" alt="Profile screen" />
</div>
-->

## Application Architecture

```mermaid
flowchart TD
    GPS["Android GPS / location services"] --> APP["Flutter Android app"]
    APP <--> LOCAL["Local cache / pending changes"]
    APP <--> SECURE["Secure token storage"]
    APP --> PDF["PDF report / Android share sheet"]
    APP <-->|HTTPS + REST + JWT| API["Node.js / Express API on Render"]
    API <-->|Mongoose| DB[("MongoDB Atlas")]
    GH["GitHub Actions"] --> APK["Unsigned, aligned APK"]
    APK --> SIGN["Local signing and verification"]
    SIGN --> RELEASE["GitHub Releases"]
```

## Technology Stack

| Layer | Technologies |
| --- | --- |
| Mobile | Flutter, Dart, Material UI, Google Fonts |
| Location | Geolocator, Wakelock Plus |
| Networking & storage | Dio, Shared Preferences, Flutter Secure Storage, Connectivity Plus |
| Profile & reports | Image Picker, Image, PDF, Share Plus |
| Backend | Node.js, Express.js, JWT, bcryptjs, Helmet |
| Database | MongoDB Atlas, Mongoose |
| Deployment & build | Render, GitHub Actions, Android SDK, APK signing tools |

## Installation

### Download the Android app

[![Download Android APK](https://img.shields.io/badge/Download%20Android%20APK-v1.0.0-C6F432?style=for-the-badge&logo=android&logoColor=C6F432&labelColor=20262D)](https://github.com/Saurav-Pandit2005/RaceRunner/releases/download/v1.0.0/RaceRunner-v1.0.0.apk)

1. Download `RaceRunner-v1.0.0.apk` using the button above.
2. Open the APK on your Android device. If Android asks, allow installation from the trusted app used to open the file.
3. Launch RaceRunner and create an account, sign in, or continue as a guest.
4. Allow precise location when starting a run, and test GPS outdoors.

The signed APK is distributed through GitHub Releases, not the Google Play Store. Internet access is required for cloud authentication and synchronization; local guest tracking does not require an account.

### Run from source

**Prerequisites:** Flutter 3.50.4 with Dart 3.14.4 (the version used for v1.0.0), Java 21, Android SDK and a physical Android device or emulator. For the backend, use Node.js 22 or newer and a MongoDB instance.

Clone the repository:

```bash
git clone https://github.com/Saurav-Pandit2005/RaceRunner.git
cd RaceRunner
```

Install dependencies and run using the deployed API:

```bash
flutter pub get
flutter run --dart-define=API_BASE_URL=https://racerunner-api.onrender.com/api
```

A physical Android device is recommended for testing live running and GPS accuracy.

### Run your own backend

Open a separate terminal in the repository:

```bash
cd backend
npm ci
```

Copy `.env.example` to `.env` and supply your own configuration.

```dotenv
PORT=5000
MONGODB_URI=<your MongoDB connection URI>
JWT_SECRET=<your own strong random secret of at least 32 bytes>
CORS_ORIGINS=
```

Keep `.env` private. Native mobile requests do not require a browser CORS origin; if testing from a browser, configure the exact permitted origins.

Start the server:

```bash
npm run dev
```

The local health endpoint is `http://localhost:5000/api/health`.

For a local Android emulator, point the app at `http://10.0.2.2:5000/api`. For a physical phone, use a reachable local development API or HTTPS deployment. Android may restrict cleartext HTTP; prefer HTTPS or configure cleartext only for local debug development if required.

## API Overview

Production base URL: `https://racerunner-api.onrender.com/api`

| Method | Endpoint | Purpose |
| --- | --- | --- |
| GET | `/health` | API and database health |
| POST | `/auth/register` | Create an account |
| POST | `/auth/login` | Sign in |
| GET | `/auth/me` | Restore authenticated account |
| GET / PUT | `/users/profile` | Read or update profile |
| GET / PUT | `/users/settings` | Read or update preferences |
| GET / POST / DELETE | `/runs` | List, save, or clear running sessions |
| GET | `/runs/stats` | Aggregate running statistics |
| GET / DELETE | `/runs/:id` | Read or delete a running session |

Protected requests use an `Authorization: Bearer <token>` header. The backend scopes profile and running data to the authenticated user.

## Project Structure

```text
RaceRunner/
├── android/                  # Android configuration and resources
├── assets/branding/          # App logo and welcome artwork
├── backend/
│   ├── config/               # Database configuration
│   ├── controllers/          # Auth, profile and run logic
│   ├── middleware/           # Authentication and error handling
│   ├── models/               # MongoDB models
│   ├── routes/               # Express API routes
│   ├── utils/                # Backend helpers and validation
│   ├── .env.example
│   └── server.js
├── lib/
│   ├── core/                 # Theme and constants
│   ├── models/               # App data models
│   ├── screens/              # Welcome, tracking, history and profile UI
│   ├── services/             # API, local storage, sync and PDF export
│   ├── widgets/              # Reusable UI components
│   └── main.dart
├── test/                     # Flutter unit and widget tests
├── .github/workflows/        # Android APK build pipeline
└── pubspec.yaml
```

## Testing & Release

Run the Flutter quality checks:

```bash
flutter analyze
flutter test
```

For the v1.0.0 build, static analysis reported no issues and all 13 Flutter tests passed. The tests include run outcome handling, profile avatar data, welcome UI, and PDF report generation.

The Android GitHub Actions workflow runs these checks, compiles an unsigned release APK, validates its package identifier, aligns it, and exports an APK artifact with a SHA-256 checksum. Release signing and verification are performed locally so the private signing key stays outside GitHub. The signed v1.0.0 APK was installed and launched on a physical Android 12 device.

## Privacy & Usage Notes

- GPS is used to calculate run metrics; accuracy depends on signal quality and device location settings.
- Guest run history stays on the device. Signed-in accounts maintain separate local and cloud records.
- Account tokens are stored using Flutter Secure Storage.
- Profile pictures are compressed and re-encoded before uploading; the original photo metadata is not included.
- Background tracking depends on Android permissions and battery management.
- The hosted API may take longer to respond after periods of inactivity.
- Keep database credentials, JWT secrets, signing keys and `android/key.properties` out of version control.

RaceRunner is designed to track running performance, not to provide medical guidance.

## Developer

**Saurav Pandit**

[![GitHub Profile](https://img.shields.io/badge/GitHub%20Profile-20262D?style=for-the-badge&logo=github&logoColor=C6F432)](https://github.com/Saurav-Pandit2005)

---

<div align="center">

**Set your distance. Track your pace. See how far you’ve come.**

[![Download RaceRunner](https://img.shields.io/badge/Download%20RaceRunner-C6F432?style=for-the-badge&logo=android&logoColor=0D0F12)](https://github.com/Saurav-Pandit2005/RaceRunner/releases/latest)

</div>
