# InviteReel

Make animated video invitations (weddings, birthdays, Diwali, Griha Pravesh,
anniversaries, naming ceremonies) on your phone and share them on WhatsApp.

- **On-device rendering.** Every frame is drawn with Flutter's canvas and
  encoded with FFmpeg on the phone (hardware H.264 via MediaCodec, MPEG-4
  fallback). No server, no paid API, works on weak internet.
- **Ads only.** AdMob rewarded ads unlock premium templates for 24 hours and
  remove the watermark; an anchored banner sits on the home screen and an
  interstitial shows after every 2nd finished video. Consent (UMP) is asked
  where required (EEA/UK).
- **Original assets.** Fonts are from Google Fonts (SIL Open Font License,
  see `assets/fonts/OFL.txt`). The three music tracks in `assets/music/` were
  generated procedurally for this app, so there are no music licensing issues.

## Project layout

| Path | What it is |
|---|---|
| `lib/templates.dart` | The template catalogue: colours, fonts, effects, sample text |
| `lib/render/invite_renderer.dart` | Draws one frame at time *t* (used by preview **and** export) |
| `lib/render/effects.dart` | Petals, confetti, sparkles, diyas, balloons, hearts, bokeh, stars |
| `lib/render/video_exporter.dart` | Frames to MP4 (720x1280, 30 fps, 15 s) with music |
| `lib/services/ad_config.dart` | **AdMob IDs (currently Google test IDs)** |
| `lib/services/ad_service.dart` | Consent, rewarded, interstitial |
| `lib/screens/` | Home, editor, export/share screens |

## Adding a template

Add an `InviteTemplate` to `lib/templates.dart`: pick a palette, effects
(`Effect.*`), an ornament, a photo frame shape, fonts and sample text. Set
`premium: true` to put it behind a rewarded ad. Run `flutter test` to render
every template once.

## Building

GitHub Actions builds an installable APK on every push to `main`
(Actions tab, then the latest run, then **InviteReel-apk**). Locally:

```
flutter pub get
flutter run            # on a connected phone
flutter build apk      # installable APK
flutter build appbundle  # for Google Play
```

## Before publishing

1. Create an AdMob app and ad units, then replace the IDs in
   `lib/services/ad_config.dart`, `android/app/src/main/AndroidManifest.xml`
   and `ios/Runner/Info.plist`.
2. Set up a privacy message in AdMob (Privacy & messaging) for GDPR consent.
3. Create an upload keystore and a release `signingConfig` in
   `android/app/build.gradle.kts` (currently signed with the debug key).
4. Change `applicationId` (`com.invitereel.app`) if you want a different
   package name. It cannot change after the first Play Store upload.
5. Add an `app-ads.txt` file to your website and link it in Play Console.
