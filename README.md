# BOO — Native macOS Notch Companion

Local-first focus companion for macOS 14+. Pixel buddy in the notch, focus timer, tasks, calendar meetings, Buddy Pass, and optional AI-provider usage meters.

**Product mix:** BOO identity (pixel companion, Buddy Pass, provider meters) + NotchOwl-inspired layout (colored Tasks / Focus / Notepad / Calendar cards).

---

## Quick start

1. Open [`dist/BOO.dmg`](dist/BOO.dmg) and drag **BOO** to Applications  
2. Or run [`dist/BOO.app`](dist/BOO.app) directly  
3. If Gatekeeper blocks: right-click → **Open** (ad-hoc signed build)  
4. Click the notch pill (or press **⌃⌥B**) to expand  
5. Gear icon → full Settings window  

---

## What is done (Core v1)

### Shell & windows
- [x] Native Swift 6 / SwiftUI + AppKit app (`app.boo.companion`)
- [x] Floating notch `NSPanel` (collapsed pill + expanded panel)
- [x] Non-notch Mac fallback (top-edge pill geometry)
- [x] Expand / collapse animation; **⌃⌥B** global toggle
- [x] **Hover-to-expand** (Settings → General → “Open notch on hover” + delay)
- [x] Full Settings window with **clickable sidebar categories**
- [x] Best-effort hide-from-screen-capture (`NSWindow.sharingType`)
- [x] Launch at login via `SMAppService`
- [x] Release `.app` + drag-to-Applications `.dmg`

### Companion & Buddy Pass
- [x] Pixel companion moods: idle, focusing, resting, timed break, fed, meeting/headset, stretch, hungry
- [x] Holiday outfits (Halloween, winter, New Year, Eid) + manual override
- [x] Persistent name, buddy number, adoption date
- [x] Buddy Pass metrics from local data + Copy Image / Save Image (aggregates only by default)

### Tasks, notepad, focus
- [x] Local SwiftData tasks: add, edit title in place, complete, reorder pagination (`+MORE`)
- [x] Only **▶** starts focus (title click = edit only)
- [x] Optional HTTP(S) URL + OPEN + domain label
- [x] Daily notepad card (one note per day)
- [x] Timestamp-based Pomodoro engine (not UI-tick timing)
- [x] Manual pause (`ON BREAK`) vs timed break
- [x] Lock / sleep pauses focus; **no auto-resume** on wake
- [x] Expanded panel becomes **key window** so task typing works (does not fall through to Siri/system)

### Calendar & Reminders
- [x] Unified Calendar settings: Apple EventKit, Google OAuth scaffold, private ICS URL
- [x] Outlook/Google via macOS Internet Accounts (through EventKit)
- [x] Read-only events (~2 weeks); dedupe across sources
- [x] Meeting lead time, JOIN / OPEN CALENDAR, ON A CALL overrun until End meeting
- [x] Apple Reminders list selection + complete write-back from BOO
- [x] Secrets (ICS URL, OAuth tokens) in Keychain

### Provider meters
- [x] Shared `UsageProvider` / `UsageSnapshot` model
- [x] Codex (experimental / unavailable by default — commercial App Server constraints)
- [x] Claude (optional org Admin API key; no invented personal quota)
- [x] Cursor (CSV import or open official usage page; no scraping)
- [x] Notch meters appear **only** when “Show in notch” is enabled in Settings → Provider Accounts (defaults **off**)

### Keep Awake & privacy
- [x] Keep Awake via IOKit assertions; duration slider; during-focus option
- [x] Documented lid-closed limitation (clamshell / firmware)
- [x] Opt-in analytics switch (non-functional until endpoint configured)
- [x] Local JSON export + delete local data

### Tests & docs
- [x] Unit/integration tests (timer, tasks, calendar dedupe, Buddy Pass meetings, Keychain, usage)
- [x] `RELEASE_NOTES.md`, `DEFERRED.md`, `TEST_RESULTS.md`

---

## What still needs to be done

Tracked also in [`DEFERRED.md`](DEFERRED.md). Priority follow-ups:

### Fix / harden soon
- [ ] Finish Google OAuth **loopback code→token exchange** when `BOO_GOOGLE_CLIENT_ID` is available  
- [ ] Persist in-progress focus session polish across force-quit edge cases  
- [ ] Richer companion sprite sheets (crisper pixel art)  
- [ ] Accessibility / VoiceOver pass on notch + Settings  
- [ ] External-display notch positioning QA beyond basic follow-display  
- [ ] Optional Dock-less accessory mode polish  

### Product features deferred (v1.x+)
- [ ] Voice “type or say” task capture  
- [ ] Plan-your-day / Wrap-up flows beyond notepad  
- [ ] Week view + Inbox navigation  
- [ ] Repeats, projects, complex deadlines  
- [ ] Reminders snooze UI  
- [ ] Focus sounds + per-session shortcuts  
- [ ] Distracting-app nudges; insights / streaks / best hours  
- [ ] Calendly / Cal.com keys  
- [ ] Time-to-leave + Maps; pre-call camera look  
- [ ] iPhone / Watch sync; Widgets; Shortcuts; Siri  
- [ ] Claude/Cursor MCP allow/deny in notch  
- [ ] Screenshot “Clips” suite  
- [ ] 25-language localization  
- [ ] Live Cursor / Codex quota APIs when officially supported  

### Distribution
- [ ] Developer ID Application signing  
- [ ] Apple notarization + staple  
- [ ] Universal Binary (`arm64` + `x86_64`) if Intel support is required  
- [ ] App Store packaging (only if requested)  

---

## How to use (day to day)

| Action | How |
|---|---|
| Expand / collapse notch | Click the **capsule to the right of the notch**, menu-bar **BOO**, or **⌃⌥B** |
| Menu bar icon | Settings → General → “Show BOO in menu bar” (default on). Left-click toggles; right-click menu |
| Hover expand | Settings → General → enable “Open notch on hover” |
| Add a task | Expand → click task field → type → Return |
| Start focus | **▶** on a task, or Focus card **Start** (uses active/first open task) |
| Pause | Focus card → Pause |
| Settings | Gear in expanded header, or menu-bar → Settings |
| Buddy Pass | Header icon; **Close** (X) or backdrop tap; Save Image uses a system save dialog |
| Show provider meters | Settings → Provider Accounts → enable per provider |

---

## Permissions

| Permission | Why |
|---|---|
| Calendar Full Access | Read upcoming meetings only |
| Reminders Full Access | Linked tasks + complete write-back |
| Notifications | Optional meeting / focus alerts |
| Accessibility (optional) | Global hotkey when BOO is not focused |

---

## Calendar access (product copy)

Connecting calendars is optional. BOO shows upcoming events from:

1. Apple Calendar on this Mac (including Google/Outlook via Internet Accounts)  
2. Direct Google OAuth when configured  
3. A private ICS feed URL stored in Keychain  

**Read-only** for calendar events. Reminders completion is the only write-back.

---

## Keep Awake limitation

Closed-lid awake on Apple Silicon typically needs **clamshell mode** (power + often an external display). BOO can assert idle/display sleep prevention while unlocked; it **cannot** override firmware lid-sleep.

---

## Build from source

```bash
# Regenerate Xcode project if needed
xcodegen generate --spec project.yml   # or the downloaded xcodegen binary

xcodebuild -project BOO.xcodeproj -scheme BOO \
  -configuration Debug -destination 'platform=macOS,arch=arm64' \
  CODE_SIGN_IDENTITY="-" AD_HOC_CODE_SIGNING_ALLOWED=YES build

xcodebuild -project BOO.xcodeproj -scheme BOO \
  -destination 'platform=macOS,arch=arm64' \
  CODE_SIGN_IDENTITY="-" AD_HOC_CODE_SIGNING_ALLOWED=YES test

./scripts/package_dmg.sh   # → dist/BOO.dmg
```

**Requirements:** macOS 14+, Xcode 27+, Apple Silicon for this packaged build.

**Google OAuth (optional):** set env `BOO_GOOGLE_CLIENT_ID` or Keychain account `google.oauth.clientID`.

---

## Privacy

- Tasks, notes, focus history, Buddy Pass, cached calendar metadata: on-device (SwiftData)  
- OAuth tokens, ICS URLs, API keys: Keychain  
- Analytics: off / inert until endpoint + privacy policy exist  
- Never transmits task titles, notes, URLs, meeting content, prompts, or credentials  

---

## Project layout

```text
BOO/
  App/           Bootstrap, DI, preferences, theme
  Platform/      Notch panel, Settings window, Keychain, hotkey, geometry
  Features/      Notch, Companion, Tasks, Focus, Calendar, Usage, Settings, KeepAwake, Notepad
  Persistence/   SwiftData models + export
  Resources/     Info.plist, entitlements, assets
  Tests/         Unit + integration
dist/            BOO.app, BOO.dmg
```

---

## Signing status

This release is **ad-hoc signed** (“Sign to Run Locally”). For public distribution: Developer ID cert → hardened runtime → `notarytool` → staple. Do not commit certificates or private keys.
