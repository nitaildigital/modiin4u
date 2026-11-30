/// Whether the app has the step counter. Off since 30 Nov 2026.
///
/// App Review turned 1.0 (11) down on 28 Nov under Guideline 5.1.1(ix): an
/// app with health or fitness data must come from an organization's
/// developer account, and the client's is a person's. HealthKit had already
/// gone (24 Nov); the step counter, read from Core Motion, was what was
/// left. On 30 Nov the client decided to take it out of the iPhone and the
/// Android app both, so the app can go live, until the account is an
/// organization's.
///
/// Off, nothing leads to it: no row in the side menu, Profile or Settings;
/// its pages and the group invitation links open home; the competition's
/// win message is not shown. Nothing reads the motion sensor or Health
/// Connect, and the builds do not ask for either — the permissions are
/// commented out in Info.plist, both InfoPlist.strings,
/// PrivacyInfo.xcprivacy and AndroidManifest.xml, AppDelegate.swift
/// leaves MotionSteps out of the build, and the `health` and `pedometer`
/// overrides (packages/) declare no platform. The screens, the panel's challenges
/// and groups, and the website are untouched. To bring it back: true here,
/// and undo those (PLAN.md, 30 Nov).
const stepCounterInApp = false;
