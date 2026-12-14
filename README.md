# Smart Dictionary — FlutLab Flutter Project

This is a Flutter conversion of the uploaded Google AI Studio source project. The archive includes Flutter app source plus Android (`android/`) and iOS (`ios/`) platform project scaffolding.

## Included features
- Offline English, Nepali and Limbu word lookup (55 original seed entries)
- Search across English, Nepali, Limbu Roman and Sirijanga forms
- Word details, meanings, example sentences, synonyms, antonyms, related words and cultural notes
- Save/remove favourite words (stored locally)
- Daily word screen
- Multiple-choice vocabulary quiz
- Light/dark mode and larger text
- Speech output using the device text-to-speech engine (device/platform support required)

## Import into FlutLab
1. Open FlutLab and choose **New Project / Import Project**.
2. Select **ZIP** and upload this archive.
3. Open `pubspec.yaml` and allow FlutLab to fetch dependencies.
4. Run the project on an Android/iOS target. If FlutLab asks to resolve packages, allow it to run `flutter pub get`.

## Notes
- This is a native Flutter project, not the original React/Vite/Capacitor web project.
- The dictionary data and supplied image assets are bundled, so basic lookup works offline.
- Speech output depends on the target device's installed TTS voices and plugin support.
- The source archive's web-only PWA installation, browser IndexedDB storage, administrator dashboard and recorded-audio management have not been ported in this first Flutter edition.
- The original seed dataset includes 55 entries. Limbu spellings and meanings should be reviewed by fluent community speakers before public release.


## Platform notes
- Android application ID: `com.example.smart_dictionary` (change before publishing if desired).
- iOS bundle identifier: `com.example.smartDictionary` (change in Xcode/FlutLab before publishing).
- iOS App Store or physical-device distribution requires Apple signing/provisioning.
- This archive now includes both platform folders, but a Flutter/Xcode/Android build has not been run in this environment. Please let FlutLab resolve packages and report any build error for correction.
