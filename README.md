# Repro (branch `rn-0.88`): shared module queue on React Native 0.88.1

On iOS, every legacy native module that does **not** implement `methodQueue` runs on **one shared serial queue**
(`com.meta.react.turbomodulemanager.queue`, `RCTTurboModuleManager.mm`). One slow call in such a module blocks calls to
**unrelated** modules on that queue. This is still true on React Native 0.88.1.

Other branches: `rn-0.89` (0.89.0-rc.3), `rn-0.88` (0.88.1, latest stable), `rn-0.81` (0.81.0: the **last version where the Old
Architecture can be switched on**, so it holds the Old vs New comparison). From 0.82 on, the New Architecture is the only one
(`RCT_NEW_ARCH_ENABLED` is forced to 1), so Old vs New cannot be compared on this branch.

## What the test does (`index.js`)
1. Fires 35 calls of `QPSlow.slow(1100)` (module with no `methodQueue`, `usleep` 1.1 s each).
2. 300 ms later it times a `ping` on: `QPVictim` (no `methodQueue`), `QPMain` (main-queue `methodQueue`), `QPOwnQueue` (own serial queue, iOS only; on Android this slot reuses `QPMain`).
3. Repeats with `QPSlowOwn` (slow module with its own queue / executor) as the workaround.
4. Logs one `QPRESULT` JSON line. Native code logs `QPTHREAD` lines with the queue / thread name and a timestamp.

## Run
```sh
npm install        # see "Install note" below
# iOS
cd ios && pod install && cd ..
npx react-native run-ios --mode Release --simulator "iPhone 16"
xcrun simctl spawn booted log stream --predicate 'eventMessage CONTAINS "QPRESULT" OR eventMessage CONTAINS "QPTHREAD"'
# Android
cd android && ./gradlew assembleRelease && cd ..
adb install -r android/app/build/outputs/apk/release/app-release.apk
adb logcat -s QPRESULT QPTHREAD
```
The run takes about 80 s. Use a Release build (no Metro needed).

Install note: this project was verified with `npm install --before=2026-11-25` (a Babel package published later was not yet
available on our registry mirror). 

## Results (RN 0.88.1, Release build)
| `ping` while 35 slow calls run | iOS (iPhone 16 sim) | Android (API 34 emu) |
|---|---|---|
| module without `methodQueue` | **38,315 ms** | **38,224 ms** |
| main-queue module | 0 ms | 38,224 ms (same thread) |
| module with own queue | 0 ms | 38,224 ms (same thread) |
| slow module has its own queue / executor | 0–1 ms | 1 ms |

iOS native log: all on `com.meta.react.turbomodulemanager.queue`. Android: all on thread `mqt_v_native`.
