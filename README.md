# Anime App (Flutter, Kitsu API)

Dio + go_router + shared_preferences only.

## Screenshots
<!-- Login | Home | Search with no results | Favourites (empty) | Favourites (filled) | Error + Retry -->

## A6 - The release build

**What was missing:** the `INTERNET` permission in
`android/app/src/main/AndroidManifest.xml`:

```xml
<uses-permission android:name="android.permission.INTERNET"/>
```

**Why debug worked without it:** the Flutter template adds this permission only to
`android/app/src/debug/AndroidManifest.xml` (and `profile`), because hot reload and
DevTools need to talk to the app. Those manifests are merged only into debug/profile
builds. A release build uses just the main manifest, so without the permission every
request fails with a connection error ("No internet connection.").

Build: `flutter build apk` -> `build/app/outputs/flutter-apk/app-release.apk`

## Part C - Spot the problem
(Write your own answers, 3 to 5 lines each.)

### 1. Test 1 (context.go): why was the heart updated? What did the console show?

### 2. Test 2 (push/pop): why is the heart still filled? What did the console show?

### 3. Which screen has the correct favourites, and which has an old copy?

### 4. How did you fix Test 2? What was hard or ugly?

### 5. What if 10 screens show the favourites?
