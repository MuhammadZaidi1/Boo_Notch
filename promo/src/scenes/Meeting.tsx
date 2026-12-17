import React from "react";
import { AbsoluteFill, interpolate, spring, useCurrentFrame, useVideoConfig } from "remotion";
import { C, FONT, MONO } from "../theme";
import { Caption, Companion, Cursor, MenuBar, NotchShape, Pill, Wallpaper, clamp, useCursorPath } from "../ui";

export const Meeting: React.FC = () => {
  const f = useCurrentFrame();
  const { fps } = useVideoConfig();
  const drop = spring({ frame: f - 12, fps, config: { damping: 9, stiffness: 120, mass: 0.8 } });
  const pressAt = 86;
  const press = interpolate(f, [pressAt, pressAt + 4, pressAt + 9], [0, 1, 0], clamp);
  const cur = useCursorPath([[0, 1250, 540], [60, 1110, 150], [80, 1062, 124], [150, 1062, 124]]);
  const win = spring({ frame: f - 96, fps, config: { damping: 16, stiffness: 130 } });
  const blobH = interpolate(drop, [0, 1], [34, 176], { extrapolateLeft: "clamp" });
  const blobW = interpolate(drop, [0, 1], [260, 400], { extrapolateLeft: "clamp" });
  return (
    <AbsoluteFill>
      <Wallpaper />
      <MenuBar />
      <NotchShape width={blobW} height={blobH} radius={34}>
        {f < 12 ? (
          <div style={{ display: "flex", alignItems: "center", justifyContent: "center", gap: 10, height: 34, fontFamily: MONO }}>
            <Companion size={22} /><span style={{ color: C.text, fontSize: 15, fontWeight: 700 }}>Meeting</span><span style={{ color: C.warning, fontSize: 15, fontWeight: 700 }}>5m</span>
          </div>
        ) : (
          <div style={{ position: "absolute", left: 0, right: 0, top: 44, padding: "0 28px", display: "flex", gap: 18, alignItems: "center", fontFamily: FONT, opacity: interpolate(drop, [0.5, 1], [0, 1], clamp) }}>
            <Companion size={76} glow />
            <div>
              <div style={{ color: "#fff", fontWeight: 800, fontSize: 28 }}>Design review</div>
              <div style={{ color: C.text2, fontWeight: 500, fontSize: 19, margin: "2px 0 10px" }}>Starts in 5 min · 2:26 PM</div>
              <div style={{ display: "inline-flex", gap: 8, alignItems: "center", background: "#E09E57", color: C.ink, borderRadius: 999, padding: "7px 18px", fontWeight: 800, fontSize: 18, scale: String(1 - press * 0.06) }}>
                <svg width="22" height="16" viewBox="0 0 22 16"><rect x="0" y="1" width="14" height="14" rx="3" fill={C.ink} /><path d="M15 6l6-3v10l-6-3z" fill={C.ink} /></svg>Join Meet
              </div>
            </div>
          </div>
        )}
      </NotchShape>
      <div style={{ position: "absolute", left: 1180, top: 330, width: 560, height: 330, borderRadius: 22, background: "#1d1f24", boxShadow: "0 40px 90px rgba(0,0,0,0.45)", opacity: win, scale: String(0.85 + 0.15 * win), overflow: "hidden", fontFamily: FONT }}>
        <div style={{ height: 40, background: "#2b2e35", display: "flex", alignItems: "center", gap: 8, padding: "0 14px" }}>
          {["#ff5f57", "#febc2e", "#28c840"].map((c) => <div key={c} style={{ width: 12, height: 12, borderRadius: 6, background: c }} />)}
          <span style={{ marginLeft: 14, color: "#aab", fontSize: 15 }}>meet.google.com/design-review</span>
        </div>
        <div style={{ display: "grid", gridTemplateColumns: "1fr 1fr", gap: 10, padding: 14 }}>
          {["#5b7fb5", "#b58a5b", "#6aa384", "#9a6bb5"].map((c, i) => <div key={i} style={{ height: 110, borderRadius: 14, background: c, display: "grid", placeItems: "center" }}><Companion size={52} blink /></div>)}
        </div>
      </div>
      <div style={{ position: "absolute", left: 0, right: 0, bottom: 370, display: "flex", justifyContent: "center", gap: 16, opacity: interpolate(f, [30, 46], [0, 1], clamp) }}>
        {["Zoom", "Meet", "Teams", "FaceTime"].map((n) => <Pill key={n} label={n} />)}
      </div>
      <Cursor x={cur.x} y={cur.y} press={press} />
      <Caption text="Join calls in a click." sub="Zoom, Meet, Teams and FaceTime. Detected automatically." from={14} to={150} />
    </AbsoluteFill>
  );
};
