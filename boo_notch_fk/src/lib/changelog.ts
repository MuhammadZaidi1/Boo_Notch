export type Kind = "New" | "Better" | "Fixed";
export type Release = { version: string; date: string; summary: string; changes: [Kind, string][] };

// Newest first. Add a release here and the changelog page, and nothing else, picks it up.
export const RELEASES: Release[] = [
  {
    version: "1.0.1",
    date: "December 2026",
    summary: "Music in the notch, a timer capsule for notch MacBooks, Focus across your devices, and provider accounts that connect properly.",
    changes: [
      ["New", "Music player in the notch for Spotify and Apple Music: animated waves in the closed notch, hover to pause or play, and an open player with artwork, title, artist, previous, next and a progress bar you can click or drag to jump anywhere in the song."],
      ["New", "Lyrics next to the player, scrolling in time with the song. If a song has none, it says so; if lyrics can't be fetched, the section disappears and the player takes the full width. Lyrics come from lrclib.net, which only receives the song and artist."],
      ["New", "On MacBooks with a notch, your timer, next meeting and companion now sit in a capsule right beside the notch. Hover it to open the notch."],
      ["New", "Focus syncs across devices: starting a focus session turns on Do Not Disturb on your Mac, and your iPhone follows if Share Across Devices is on. It turns off when the session ends, and never switches off a Do Not Disturb you set yourself."],
      ["New", "Music can be turned off in Settings → General. It is on by default."],
      ["Better", "Provider accounts rebuilt. Press Connect once: Boo detects an existing sign-in, or installs and signs in with the provider's own tools and carries on by itself. No setup instructions to read."],
      ["Better", "Claude reads Claude Code's own sign-in. Codex reads the account's live usage and falls back to its local session log. Cursor reads usage from the Cursor app you are signed in to (macOS asks once to let Boo read it)."],
      ["Better", "The notch remembers your tab. Leave it open on Music, Keep Awake or Insights, and hovering it again brings you back to the same tab until you click the icon to return to the main view."],
      ["Fixed", "On MacBooks with a notch, the closed notch now sits flush with the housing instead of showing side ears."],
      ["Fixed", "Connect buttons that stayed on \"Not connected\" even when you were already signed in, because Boo could not find the provider's command-line tool."],
    ],
  },
  {
    version: "1.0.0",
    date: "Initial release",
    summary: "The first Boo Notch: a focus companion that lives in the notch.",
    changes: [
      ["New", "Notch companion with a collapsed pill and an expanded workspace, and a pixel buddy with a shareable Buddy Pass."],
      ["New", "Focus timer with pause, timed breaks, and automatic pause on lock and sleep."],
      ["New", "Tasks, a daily note and Apple Reminders, plus Apple Calendar and iCal links (Google, Outlook, Apple) with a one-click Join for meetings."],
      ["New", "Claude, Codex and Cursor usage meters that never invent a percentage."],
      ["New", "Keep Awake, with its lid-closed limits documented."],
      ["Better", "Settings open as a full native window with a sidebar."],
      ["Fixed", "The timer runs on timestamps, so a UI refresh never changes elapsed time."],
    ],
  },
];
