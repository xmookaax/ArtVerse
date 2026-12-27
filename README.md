# ArtVerse

A Flutter museum companion for Android and Chrome. Explore The Metropolitan Museum of Art by department, search by artist or keyword, zoom in on an image, and arrange favorites into named collections.

[Watch the walkthrough](ArtVerse-demo.mp4) · [Browse all screenshots](screenshots/) · [Firestore rules](firestore.rules)

<p>
<img src="screenshots/05-home.png" width="23%" alt="Daily artwork">
<img src="screenshots/06b-gallery.png" width="23%" alt="European paintings">
<img src="screenshots/08-details.png" width="23%" alt="Artwork details and credit">
<img src="screenshots/09-saved.png" width="23%" alt="Personal collections">
</p>

## Try it locally

Use Flutter 3.50.4 with Dart 3.14.4. For Android, install Android SDK 36, build tools 36.0.0, the Flutter SDK's NDK version and a JDK compatible with Gradle 9.5. The minimum supported Android API level is 24.

```sh
flutter pub get
flutter run -d chrome
```

On the configured Windows workspace, run `./tool/artverse.ps1 preview` to restart the existing web build at [localhost](http://localhost:48232). Use `./tool/artverse.ps1 web` or `./tool/artverse.ps1 apk` to rebuild with the matching local Firebase client configuration.

Choose **Explore as guest** for local collections without Firebase. Guest data stays on that installation or browser origin. Leaving guest mode keeps it available for the next guest session on the same device. Guest data does not migrate to a signed-in account. Online browsing uses the museum's free API without a key.

## Screens

| Area | Screens and behavior |
| --- | --- |
| Entry | 1. Animated splash and session check · 2. Three-slide onboarding with Skip · 3. Login, Google sign-in and email reset · 4. Sign up |
| Museum | 5. Daily selection and weekly feature · 6. Departments · 7. Staggered gallery with Load more · 8. Artwork details, date, medium and credit · 9. Full-screen pinch and double-tap zoom · 10. Search |
| Personal | 11. Likes and named collections · 12. Collection contents · 13. Profile, dark theme, image quality and logout |

Tap the heart for a quick like. To add or remove a work in a named collection, open the artwork and choose **Save to collection**. The checkmarks show current membership.

## Connect Firebase

The original project uses the Spark plan and the default Firestore database in Europe. Client configuration is supplied at build time. For a new checkout, obtain the two local configuration files from the project owner or create them using [the example](firebase.example.json).

1. Register a web app and an Android app with package `com.zima.artverse`. In Authentication, enable Email/Password and Google. Authorize the web preview domain, including `localhost` for local development.
2. Add the Android signing certificate SHA-1 in Firebase Project settings. Register each debug or release certificate you use. Download the refreshed Android configuration after enabling Google sign-in.
3. Copy `firebase.example.json` to `android.local.json` and `web.local.json`. Use each app's own Firebase API key and app ID. Use the project number for `SENDER_ID`. Set `WEB_CLIENT_ID` to the Google OAuth web client ID (type 3), including for Android. Never place a service account key or OAuth client secret here.
4. For a new project, create Firestore in production mode and deploy [firestore.rules](firestore.rules) with `firebase deploy --only firestore:rules --project YOUR_PROJECT_ID`. Each user owns `users/{uid}` and `users/{uid}/collections/{id}`. The reserved document `likes` stores liked object IDs. Other paths are denied by default.
5. Publish the numeric Remote Config parameter `featured_department`. Set it each week to an ID from [departments.json](assets/departments.json). The first published value is 10 for Egyptian Art. The app falls back to 11 for European Paintings.

```sh
flutter run -d chrome --dart-define-from-file=web.local.json
flutter build web --release --dart-define-from-file=web.local.json
node tool/preview.cjs
flutter build apk --release --dart-define-from-file=android.local.json
```

Open [localhost](http://localhost:48232) after starting the preview server. Run the APK command in a separate terminal. The output is `build/app/outputs/flutter-apk/app-release.apk`. For release signing the local build reads `android/key.properties` with `storeFile`, `storePassword`, `keyAlias` and `keyPassword`. The store path is relative to `android/`. Keep the keystore and password file private and backed up. Without this file, Gradle uses a debug certificate for local testing.

## Data and verification

[The Met Collection API](https://metmuseum.github.io/) provides departments and object details under v1. The retired v1 search was replaced by v1.1 search with `hasImages=true`, offsets and 60 IDs per page. The gallery fetches object records four at a time and skips records without usable images. Results depend on public image availability. Nineteen public-domain works are bundled for instant display, daily rotation and limited offline use. Full-resolution zoom requests the original online image.

[Catalog metadata, credits and object links](assets/works.json) come from The Metropolitan Museum of Art's [Open Access program](https://www.metmuseum.org/about-the-met/policies-and-documents/open-access). DM Serif Display and DM Sans are distributed with their OFL licenses in assets. ArtVerse is an independent project.

```sh
flutter analyze lib test
flutter test
flutter test --dart-define=CAPTURE=true
```

The widget test follows the guest journey with bundled artwork and mock local storage. Captures use a 390 × 844 logical canvas at 2× resolution. The short silent video sequences those captures. Rebuild it in PowerShell using `./tool/demo.ps1` with FFmpeg on PATH. Firebase sign-in and live catalog behavior require separate online checks.
