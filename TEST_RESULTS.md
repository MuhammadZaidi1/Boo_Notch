# Test results — BOO Core v1

**When:** 2026-12-16  
**Host:** macOS 27.0 / arm64 / Xcode 27.3  
**Command:** `xcodebuild -project BOO.xcodeproj -scheme BOO -destination 'platform=macOS,arch=arm64' test`

## Outcome

**TEST SUCCEEDED**

| Suite | Result |
|---|---|
| FocusTimerEngineTests | passed (2) |
| TaskServiceTests | passed (3) |
| UsageAndCalendarTests | passed (4) |
| KeychainStoreTests | passed (1) |

All listed unit/integration cases passed.

## Build

- Debug `xcodebuild` → **BUILD SUCCEEDED**
- Release package via `scripts/package_dmg.sh` → see `dist/BOO.dmg`
