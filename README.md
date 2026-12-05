# barom_me_app

A new Flutter project.

## Environments

Three flavors are available, selected via the entry-point target:

| Entry point | Command | API base URL |
|---|---|---|
| Local dev | `fvm flutter run -t lib/main_dev.dart` | `http://127.0.0.1:8000/api/v1` |
| Staging | `fvm flutter run -t lib/main_stage.dart` | `https://staging-api.barom.me/api/v1` |
| Production | `fvm flutter run -t lib/main_production.dart` | `https://barom.me/api/v1` |

`lib/main.dart` also runs the local dev flavor.

For a physical phone/device on the same LAN, point dev at your machine:

```bash
fvm flutter run -t lib/main_dev.dart --dart-define=API_HOST=192.168.1.10
```
# barom_me_app

## Releasing a new APK

1. Raise `version:` in `pubspec.yaml`. The number after `+` (the build) must go
   up every release, e.g. `1.1.0+2` → `1.2.0+3`.
2. Build, signed with the release key:

   ```bash
   flutter build apk --release -t lib/main_production.dart
   ```

   Signing needs `android/key.properties` and `android/app/barom-release.jks`.
   Both are git-ignored and **must be backed up**: every future APK has to be
   signed with the same key, or phones refuse to install it over the old app.
   Without them a release build stops with an error (debug builds still work).
3. Upload `build/app/outputs/flutter-apk/app-release.apk` to the download link.
4. On the server, set these in `hrms-backend/.env.production`, then reload them
   with `docker compose -f docker-compose.prod.yml up -d backend` (a plain
   `restart` does not re-read the file):

   ```
   MOBILE_LATEST_VERSION=1.2.0
   MOBILE_LATEST_BUILD=3
   MOBILE_DOWNLOAD_URL=https://…/barom.apk
   # Only when old apps must stop working (they get an "Update required" screen):
   MOBILE_MIN_BUILD=3
   ```

The app sends `X-App-Version`, `X-App-Build` and `X-App-Platform` with every
request and asks `GET /api/v1/app-version` on startup: older than the latest
build shows a "New version available" banner; older than the minimum shows a
full "Update required" screen (any API call answers 426). Apps from before
build 2 send no build number and are never blocked.

If the saved login can't be read after an update (some phones can't decrypt
it), the app clears it and shows the login screen instead of hanging; Android
backup of the app's data is turned off for the same reason.
