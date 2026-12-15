# BOO 1.0.0 — Core v1 Release Notes

**Date:** 2026-12-16  
**Bundle ID:** `app.boo.companion`  
**Architecture:** arm64 (Apple Silicon)

## New

- Native macOS notch companion with collapsed pill and expanded NotchOwl-inspired workspace
- Pixel companion with mood states (idle, focusing, resting, break, fed, meeting/headset, stretch, hungry) and holiday outfits
- Buddy Pass with local metrics and Copy/Save PNG (aggregates only by default)
- Colored cards: Tasks, Focus timer, daily Notepad, Calendar
- Focus timer engine based on timestamps (pause vs timed break; lock/sleep pause; no auto-resume)
- Calendar: Apple EventKit (incl. Google/Outlook via Internet Accounts), Google OAuth scaffold, private iCal feeds
- Apple Reminders list import + complete write-back
- Meeting JOIN / OPEN CALENDAR / ON A CALL overrun until End meeting
- Provider meter framework for Codex, Claude Code, and Cursor (honest unavailable / local-estimate states)
- Keep Awake (IOPM assertions) with documented lid-closed limitations
- Full Settings window with sidebar sections
- Launch at login via `SMAppService`
- Local JSON export and delete-local-data

## Better

- Settings open as a full native window; closing does not reset task/timer/notch state
- Screen-capture exclusion is best-effort via `NSWindow.sharingType`

## Fixed / correctness

- Timer UI refresh does not define elapsed time
- Usage meters never fabricate subscription percentages
- Calendar event deduplication across providers

## Known limitations

- Google OAuth code exchange requires `BOO_GOOGLE_CLIENT_ID` (and completing the loopback token exchange in a follow-up when credentials are available)
- Codex commercial App Server path is experimental/unavailable by default
- Cursor live API unavailable — CSV import or open official usage page
- Ad-hoc signed DMG; Gatekeeper may warn until Developer ID + notarization
- See [DEFERRED.md](DEFERRED.md) for postponed product features
