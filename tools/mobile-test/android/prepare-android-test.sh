#!/bin/bash
set -e

# Use the environment variable to target a specific device
if [ "$DEVICE_ID" = "" ]; then
  echo "Target device: default"
  TARGET=""
else
  echo "Target device: $DEVICE_ID"
  TARGET="-s $DEVICE_ID"
fi

SCRIPT_BASE_DIR="$( cd "$( dirname "$0" )" && pwd )"
NODEJS_BASE_DIR="$( cd "$( dirname "$0" )" && cd .. && cd .. && cd .. && pwd )"
TEST_APP_BASE_DIR="$( cd "$( dirname "$0" )" && cd testnode/ && pwd )"
TEST_PROXY_TARGETDIR="$( cd "$NODEJS_BASE_DIR" && mkdir -p ./out/android.release/ && cd ./out/android.release/ && pwd )"
ADB_TIMEOUT="${ADB_TIMEOUT:-15}"
ADB_INSTALL_TIMEOUT="${ADB_INSTALL_TIMEOUT:-180}"
REMOTE_TEST_APK=/data/local/tmp/nodejs-mobile-test.apk

# TARGET intentionally expands to either nothing or the two words -s <id>.
# shellcheck disable=SC2086
adb_call() {
  timeout "$ADB_TIMEOUT" adb $TARGET "$@"
}

# API24 emulators have repeatedly hung in `adb install` streaming mode without
# producing any output. Push first, then install from local storage, with a
# separate deadline for each stage.
adb_install() {
  timeout "$ADB_TIMEOUT" adb $TARGET push \
    "$TEST_APP_BASE_DIR/app/build/outputs/apk/debug/app-debug.apk" \
    "$REMOTE_TEST_APK" || return
  timeout "$ADB_INSTALL_TIMEOUT" adb $TARGET shell pm install -r \
    "$REMOTE_TEST_APK"
}

# Remove symbolic links, which make the Android asset package invalid.
set +e
unlink "$NODEJS_BASE_DIR/test/fixtures/wasi/subdir/input_link.txt"
unlink "$NODEJS_BASE_DIR/test/fixtures/wasi/subdir/loop1"
unlink "$NODEJS_BASE_DIR/test/fixtures/wasi/subdir/loop2"
unlink "$NODEJS_BASE_DIR/test/fixtures/wasi/subdir/outside.txt"
set -e

# Build once without retaining a Gradle JVM during the emulator test sweep.
# The daemon can reserve 1.5 GB after APK assembly, alongside QEMU and the app.
# Maven Central has returned bursts of HTTP 429 from hosted-runner IPs, so retry
# the dependency resolution a bounded number of times.
GRADLE_ATTEMPTS="${GRADLE_ATTEMPTS:-3}"
GRADLE_BUILD_TIMEOUT="${GRADLE_BUILD_TIMEOUT:-600}"
build_ok=0
for ((attempt=1; attempt<=GRADLE_ATTEMPTS; attempt++)); do
  if ( cd "$TEST_APP_BASE_DIR" &&
       timeout "$GRADLE_BUILD_TIMEOUT" ./gradlew --no-daemon --max-workers=2 assembleDebug ); then
    build_ok=1
    break
  fi
  if (( attempt == GRADLE_ATTEMPTS )); then break; fi
  delay=$((attempt * 15))
  echo "::warning::Test APK build failed (attempt $attempt/$GRADLE_ATTEMPTS); retrying in ${delay}s" >&2
  sleep "$delay"
done
[ "$build_ok" -eq 1 ] || {
  echo "::error::Test APK build failed after $GRADLE_ATTEMPTS attempts" >&2
  exit 1
}

# Copy the Android proxy to the target directory.
cp "$SCRIPT_BASE_DIR/node-android-proxy.sh" "$TEST_PROXY_TARGETDIR/node"

# test.py loads every suite's config up front, and test/sea/testcfg.py resolves
# out/Release/node at config time (it predates cross-compiled layouts and raises
# if the host binary is absent). We don't build a host binary, so point it at the
# proxy to keep config from crashing; sea tests themselves are excluded from the
# mobile run (single-executable apps aren't supported on mobile).
mkdir -p "$NODEJS_BASE_DIR/out/Release"
ln -sf ../android.release/node "$NODEJS_BASE_DIR/out/Release/node"

echo "Stopping the existing test app..."
adb_call shell 'am force-stop nodejsmobile.test.testnode'
adb_call logcat -c

echo "Installing the test APK (timeout ${ADB_INSTALL_TIMEOUT}s)..."
if ! install_output=$(adb_install); then
  echo "::warning::ADB install failed or timed out; reconnecting once" >&2
  adb_call reconnect offline >/dev/null 2>&1 || true
  timeout 60 adb $TARGET wait-for-device || {
    echo "::error::ADB did not reconnect after install failure" >&2
    exit 1
  }
  if ! install_output=$(adb_install); then
    echo "::error::ADB install failed after reconnect" >&2
    printf '%s\n' "$install_output" >&2
    exit 1
  fi
fi
printf '%s\n' "$install_output"
case "$install_output" in
  *Success*) ;;
  *)
    echo "::error::ADB install did not report Success" >&2
    exit 1
    ;;
esac
adb_call shell rm -f "$REMOTE_TEST_APK" >/dev/null || true

# Start the test app without parameters so it copies the bundled test assets to
# a writable location (the app reports COPYASSETS:PASS/FAIL when done).
adb_call shell 'am start -n nodejsmobile.test.testnode/nodejsmobile.test.testnode.MainActivity' > /dev/null

# Poll the log buffer until COPYASSETS appears (see node-android-proxy.sh for why
# this replaced the old stream-and-kill wait). The copy can take a while on a
# large test suite, so allow a generous timeout.
TIMEOUT="${COPYASSETS_TIMEOUT:-180}"
RESULT=1
for _ in $(seq 1 "$TIMEOUT"); do
  line=$(adb_call logcat -d -b main -v raw -s TestNode:V 2>/dev/null | grep -m1 '^COPYASSETS:' || true)
  if [ -n "$line" ]; then
    case "$line" in
      COPYASSETS:PASS*) RESULT=0 ;;
      *) RESULT=1 ;;
    esac
    break
  fi
  sleep 1
done

# Echo the raw stdout and stderr.
adb_call shell 'logcat -d -b main -v raw -s TestNode:V -s nodejs'

[ "$RESULT" -eq 0 ] || exit 1
