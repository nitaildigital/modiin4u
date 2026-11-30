# pedometer 4.2.0, Android only

A copy of [pedometer 4.2.0](https://pub.dev/packages/pedometer/versions/4.2.0)
(`lib/` and `android/` byte for byte, MIT licence in `LICENSE`), used through
`dependency_overrides` in the app's `pubspec.yaml`, as
`packages/health_android_only` is for `health`.

The only change is in `pubspec.yaml`: the plugin declares Android and not iOS.
Android's live step count reads the phone's step sensor through it as
before. The iPhone app never used it — it counts with Core Motion directly
(`MotionSteps` in `ios/Runner/AppDelegate.swift`) — but the published
package still put its own Core Motion pod into the iPhone build. Since
30 Nov 2026 the iPhone app has no step counter and no motion code at all
(`lib/features/steps/steps_in_app.dart`; App Review, Guideline 5.1.1(ix)),
so the pod had to go.

To move to a newer `pedometer`, copy its `lib/`, `android/`, `LICENSE` and
`pubspec.yaml` here again and take `ios:` out of the plugin's platforms.

**Since 30 Nov 2026 the plugin declares no platform at all** (the `plugin:`
block in `pubspec.yaml` is commented out), as `health_android_only` does,
while the app has no step counter. The Dart code compiles as before. To
bring the step counter back, restore that block.
