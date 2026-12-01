# Om Mobile: build steps (all free)
1. Google Sheet: create a new Sheet in your father's Google account > Extensions > Apps Script > paste Code.gs > Deploy > New deployment > Web app > Execute as: Me, Who has access: Anyone > copy the Web app URL. Keep this URL private.
2. Paste that URL into `sheetUrl` at the top of lib/main.dart.
3. Install Flutter (flutter.dev). Then:
   flutter create om_mobile
   cd om_mobile
   flutter pub add http image_picker shared_preferences url_launcher
   (replace om_mobile/lib/main.dart with this lib/main.dart)
4. android/app/src/main/AndroidManifest.xml: set android:label="Om Mobile" and, inside <manifest>, add:
   <queries><intent><action android:name="android.intent.action.DIAL"/><data android:scheme="tel"/></intent></queries>
5. Build: flutter build apk --release
   APK: build/app/outputs/flutter-apk/app-release.apk (copy to the phone and install)
