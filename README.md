# PlantVision — hackathon MVP source overlay

This is a source starter, NOT a compiled app, full generated Serverpod project, or deployed service. It was not compiled or tested in this environment. It uses Flutter, camera, generic ML Kit image labels, Serverpod, and PostgreSQL. It does NOT identify plant species automatically: users manually confirm the name. AI labels are generic. It saves text notes, not photos. Public shared demo history is not private and has no authentication. Do not deploy real personal data. Add authentication before any production use.

## Windows setup
1. Install Flutter 3.44.4+ and Serverpod CLI 4, Android Studio, and Git. Run `flutter doctor`, `serverpod doctor`.
2. Extract this zip. In PowerShell, navigate to the extracted folder (the one containing this README).
3. Run `serverpod create plant_vision` and select Flutter and PostgreSQL/database. If prompted about features, keep database enabled. Do not choose a project name other than plant_vision.
4. From the same parent folder, run `./install-overlay.ps1` (PowerShell syntax: `.\install-overlay.ps1`). This copies source, installs Flutter packages, generates Serverpod code and creates a migration. Review output for errors.
5. Check Android camera permission in `plant_vision_flutter/android/app/src/main/AndroidManifest.xml`, inside `<manifest>` and before `<application>`: `<uses-permission android:name="android.permission.CAMERA" />`.
6. Check Android min SDK for installed ML Kit package (see pub.dev package requirements). Set `minSdk = 23` or higher in `android/app/build.gradle.kts` if necessary, and satisfy the plugin's compile SDK requirement. Check Gradle/Android SDK compatibility. For iOS add NSCameraUsageDescription to Info.plist and follow the package's iOS setup; this starter is Android-first.
7. From `plant_vision` root, run `serverpod start`. If prompted to apply migrations, accept. Verify the starter server runs and test the app on a real Android device. For physical phones, localhost may not work: use the cloud API URL as below, or configure a reachable development server URL.
8. Deploy from project root: `serverpod cloud launch`. Sign in in browser, create a project with database enabled, and wait for rollout. Record the Web and API URLs printed by the CLI. Do not share passwords or tokens. The cloud URL is real only after your deployment succeeds.
9. For Android build against cloud, use the generated app's SERVER_URL configuration, e.g. from `plant_vision_flutter`: `flutter run -d <your-android-device-id> --dart-define=SERVER_URL=https://<actual-project-id>.api.serverpod.space/` (replace with the exact API URL printed by your deployment). If the scaffold's URL configuration differs, use its `lib/client.dart` and `assets/config.json` guidance. Do not use the web URL as the API endpoint.
10. Test capture, generic labels, manual plant name, save and history on real phone against cloud. Do not submit until verified. `serverpod cloud deploy` for subsequent changes.

## Source files
- plant_vision_flutter/lib/main.dart — Flutter UI, camera, generic ML labels, history
- plant_vision_server/lib/src/plant/plant_endpoint.dart — save/list endpoint
- plant_vision_server/lib/src/plant/plant_scan.spy.yaml — PostgreSQL table definition

## Documentation
- https://docs.serverpod.dev/quickstart
- https://docs.serverpod.dev/cloud/getting-started/launch
- https://docs.serverpod.dev/concepts/data-and-the-database/database/migrations
- https://pub.dev/packages/google_mlkit_image_labeling
