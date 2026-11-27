> **Branch `rn-0.81`: Old vs New Architecture comparison.** 0.81 is the last React Native version where the Old Architecture can be switched on.
> From 0.82 on only the New Architecture exists, so the later versions are in other branches: `rn-0.89` (0.89.0-rc.3, default) and `rn-0.88` (0.88.1, latest stable). They show the same blocking on iOS.

# Repro: iOS New Architecture puts every legacy module without a `methodQueue` on one shared serial queue

Reproducer for a behavior change in React Native 0.75+ (PR #44916, "ship shared module queue").
It shows that one slow call in a legacy native module blocks calls to **unrelated** legacy modules on iOS
when the New Architecture is on. With the Old Architecture the same code does not block.

React Native 0.81.0, plain template app plus one local pod / one Kotlin file (`QueueProbe`).

## What the test does (`index.js`)

1. Fires 35 calls of `QPSlow.slow(1100)` (a module with no `methodQueue`, `usleep` for 1.1 s each).
2. After 300 ms it times a `ping` on four other modules:
   - `QPVictim` – legacy module, no `methodQueue` (the innocent module)
   - `QPMain` – `methodQueue` returns the main queue (control)
   - `QPOwnQueue` – `methodQueue` returns its own serial queue (iOS only; on Android this slot reuses `QPMain`)
3. Repeats with `QPSlowOwn`, a slow module that has its own queue / executor, to show the workaround.
4. Logs one line starting with `QPRESULT` (JSON). Native logs `QPTHREAD` lines with the queue / thread name and a timestamp.

## Run it

```sh
yarn install   # or npm install
```

### iOS (switch architecture with the env var, then rebuild)

```sh
cd ios
RCT_NEW_ARCH_ENABLED=0 pod install   # Old Architecture
# or
RCT_NEW_ARCH_ENABLED=1 pod install   # New Architecture
cd ..
npx react-native run-ios --mode Release
# read the result from the device log:
xcrun simctl spawn booted log stream --predicate 'eventMessage CONTAINS "QPRESULT" OR eventMessage CONTAINS "QPTHREAD"'
```

### Android (`android/gradle.properties`: `newArchEnabled=false|true`)

```sh
cd android && ./gradlew assembleRelease && cd ..
adb install -r android/app/build/outputs/apk/release/app-release.apk
adb logcat -s QPRESULT QPTHREAD
```

The run takes about 80 s. Use a Release build so Metro is not needed.

## Results (iPhone 16 simulator, Release, RN 0.81.0)

| `ping` while 35 slow calls run | Old Arch | New Arch |
|---|---|---|
| module without `methodQueue` | 0 ms | **38,302 ms** |
| main-queue module | 0 ms | 0 ms |
| module with own `methodQueue` | 0 ms | 0 ms |
| slow module has its own `methodQueue` | 1 ms | 1 ms |

Android (API 34 emulator): both architectures run all legacy modules on one thread
(`mqt_native_modules` old, `mqt_v_native` new), so the `ping` waits about 38 s in both. That matches the
"parity with android's queue model" goal in the PR. The iOS Old Architecture is the only mode that isolates modules.
Note: on Android Old Arch, `setTimeout` is also a native module call on that thread, so the JS stopwatch under-reports there.
Use the native `QPTHREAD` timestamps instead.
