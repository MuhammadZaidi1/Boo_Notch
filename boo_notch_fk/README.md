# Boo Notch website

Next.js (App Router) site for Boo Notch. Pages: `/` and `/best-mac-notch-apps`.

```bash
npm run dev      # http://localhost:3000
npm run lint && npm run build
```

## Videos and screenshots

`video/` is a Remotion project cloned from the app's promo, with feature clips and stills added.
It renders into `public/videos` and `public/images`.

```bash
cd video
npx remotion studio
npx remotion render BooPromo ../public/videos/hero.mp4 --crf=22
npx remotion render Clip-focus ../public/videos/focus.mp4 --crf=24   # also Clip-meeting, Clip-insights, Clip-awake
npx remotion still Frame-open ../public/images/open.png               # also Frame-insights, Frame-awake, Frame-meet
```

## Before deploying

Set `SITE.url` in `src/lib/site.ts` to the real domain.
