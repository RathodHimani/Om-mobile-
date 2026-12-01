# Om Mobile — Android APK build package

This package contains the Flutter app source plus a GitHub Actions workflow that builds a release APK.

## Build APK using GitHub Actions
1. Create a GitHub repository and upload all files/folders from this package.
2. Open the repository's **Actions** tab.
3. Select **Build Om Mobile APK** and click **Run workflow** (or push to `main`).
4. When the workflow succeeds, open the run and download the `om-mobile-release-apk` artifact. It contains `app-release.apk`.

## Google Sheets sync setup (optional)
The app currently has `PASTE_APPS_SCRIPT_URL_HERE` in `lib/main.dart`. To enable cloud sync:
1. Create a Google Sheet in the account that should own the data.
2. Open **Extensions → Apps Script**, paste `Code.gs`, and save.
3. Deploy as a **Web app**, execute as the sheet owner, and grant the access required for your use.
4. Copy the deployment URL into `sheetUrl` in `lib/main.dart` before building.

Without this URL, the app can still use its local on-device storage, but Google Sheets sync will not work. Keep the deployment URL private and review the access setting carefully because the script stores buyer details and phone IMEIs.
