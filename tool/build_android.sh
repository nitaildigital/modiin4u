#!/usr/bin/env bash
# Builds the Android app with its Google Places key.
#
# The car park page fetches Google's details for a car park (hours, rating,
# photos) with the Android Places key from .env.local
# (GOOGLE_PLACES_ANDROID_KEY). That key is restricted in Google Cloud to the
# app's package and signing certificate, and Google checks both on every
# request, so the certificate's SHA-1 is compiled in too: the debug
# keystore's by default, or the release one's with ANDROID_CERT_SHA1 set.
#
#   tool/build_android.sh              # debug APK
#   tool/build_android.sh --release    # release APK
#   tool/build_android.sh --aab        # release App Bundle, for Google Play
#
# For Play, set ANDROID_CERT_SHA1 (in .env.local, or in the environment, which
# wins) to the *app signing* key's SHA-1 from Play Console (Setup → App
# signing, classical key): Play re-signs the bundle with that key, and
# it is the certificate Google sees on the Places requests. The same SHA-1
# must be on the Android Places key in Google Cloud. The upload key
# (android/key.properties) only signs what is sent to Play.
#
# The website's Maps key is never used here (CLAUDE.md).
set -euo pipefail
cd "$(dirname "$0")/.."

get() {
  python3 -c "
import sys
for line in open('.env.local', encoding='utf-8'):
    line = line.rstrip('\n')
    if line.strip() and not line.lstrip().startswith('#'):
        k, _, v = line.partition('=')
        if k == sys.argv[1]:
            print(v.strip()); break
" "$1"
}

MODE=debug
KIND=apk
[ "${1:-}" = "--release" ] && MODE=release
[ "${1:-}" = "--aab" ] && { MODE=release; KIND=appbundle; }

CERT="${ANDROID_CERT_SHA1:-}"
# For Play it may also be kept in .env.local, so a bundle is not built with
# the debug certificate for want of typing it. Only for the bundle: the other
# builds are installed as they are signed here.
if [ -z "$CERT" ] && [ "$KIND" = appbundle ]; then
  CERT="$(get ANDROID_CERT_SHA1)"
  [ -n "$CERT" ] || echo "ANDROID_CERT_SHA1 is not set: this bundle gets the debug certificate" >&2
fi
if [ -z "$CERT" ]; then
  CERT=$(keytool -list -v -keystore "$HOME/.android/debug.keystore" \
    -alias androiddebugkey -storepass android -keypass android 2>/dev/null \
    | sed -n 's/.*SHA1: //p' | head -1)
fi

# Where a sign-up or password e-mail sends the reader back: the website's
# /auth/callback, which every mail app can open. The app's own default
# (app.modiin4u.co.il) only redirects there since the launch, and is the
# panel's web build's too, so the phone builds set it here. It is in
# Supabase's redirect allow-list (LAUNCH_RUNBOOK.md).
AUTH_REDIRECT="${AUTH_REDIRECT_URL:-https://www.modiin4u.co.il/auth/callback}"

# The Places key under either name: GOOGLE_PLACES_ANDROID_KEY, or
# GOOGLE_PLACE_API_ANDROID as some machines' .env has it.
PLACES_KEY="$(get GOOGLE_PLACES_ANDROID_KEY)"
[ -n "$PLACES_KEY" ] || PLACES_KEY="$(get GOOGLE_PLACE_API_ANDROID)"

flutter build "$KIND" --"$MODE" \
  --dart-define=PLACES_ANDROID_KEY="$PLACES_KEY" \
  --dart-define=PLACES_ANDROID_CERT="$CERT" \
  --dart-define=AUTH_REDIRECT_URL="$AUTH_REDIRECT"
