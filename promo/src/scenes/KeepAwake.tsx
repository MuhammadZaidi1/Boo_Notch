import React from "react";
import { AbsoluteFill, Easing, interpolate, useCurrentFrame } from "remotion";
import { C, FONT, MONO } from "../theme";
import { Caption, Cursor, MenuBar, Wallpaper, clamp, useCursorPath } from "../ui";

const lines = ["$ claude", "● Reading src/auth.ts", "● Editing 3 files", "● Running tests…", "✓ 42 passed", "● Opening pull request", "✓ Done. Waiting for review"];

export const KeepAwake: React.FC = () => {
  const f = useCurrentFrame();
  const lid = interpolate(f, [60, 95], [0, 1], { ...clamp, easing: Easing.bezier(0.4, 0, 0.2, 1) });
  const started = f > 34;
  const press = interpolate(f, [30, 34, 39], [0, 1, 0], clamp);
  const cur = useCursorPath([[0, 760, 700], [26, 1118, 372], [90, 1118, 372]]);
  const secs = 4 * 3600 - Math.floor(f * 3.7);
  const t = `${Math.floor(secs / 3600)}:${String(Math.floor((secs % 3600) / 60)).padStart(2, "0")}:${String(secs % 60).padStart(2, "0")} left`;
  const shown = Math.min(lines.length, Math.floor(Math.max(0, f - 40) / 13));
  return (
    <AbsoluteFill style={{ fontFamily: FONT }}>
      <Wallpaper />
      <MenuBar />
      <div style={{ position: "absolute", left: 160, top: 210, width: 780, borderRadius: 26, background: "#1c1f2b", color: "#fff", padding: 36, boxShadow: "0 40px 90px rgba(0,0,0,0.4)" }}>
        <div style={{ display: "flex", alignItems: "center", gap: 20 }}>
          <div style={{ fontSize: 52 }}>{started ? "☕" : "🫖"}</div>
          <div style={{ flex: 1 }}>
            <div style={{ fontSize: 44, fontWeight: 800, fontVariantNumeric: "tabular-nums" }}>{started ? t : "Off"}</div>
            <div style={{ fontSize: 20, color: C.text2 }}>{started ? "Keep Awake on · stays awake with lid closed" : "Your Mac sleeps as usual"}</div>
          </div>
          <div style={{ background: started ? "#ffffff22" : "#5b6cf0", padding: "12px 30px", borderRadius: 999, fontWeight: 800, fontSize: 22, scale: String(1 - press * 0.06) }}>{started ? "Stop" : "Start"}</div>
        </div>
        <div style={{ marginTop: 30, background: "#ffffff10", borderRadius: 16, padding: "18px 22px", fontSize: 21, display: "flex", justifyContent: "space-between" }}><span>Keep awake during focus sessions</span><span style={{ color: C.success }}>On</span></div>
        <div style={{ marginTop: 12, background: "#ffffff10", borderRadius: 16, padding: "18px 22px", fontSize: 21, display: "flex", justifyContent: "space-between" }}><span>Keep the screen on</span><span style={{ color: C.text2 }}>Off</span></div>
      </div>
      <div style={{ position: "absolute", left: 1010, top: 250, width: 760,  }}>
        <div style={{ transformOrigin: "50% 100%", scale: `1 ${1 - lid * 0.95}`, width: 640, height: 400, margin: "0 auto", borderRadius: "22px 22px 6px 6px", background: "#0e0f13", border: "10px solid #2c2d33", boxSizing: "border-box", overflow: "hidden", padding: 20, fontFamily: MONO, color: "#cfe9d6", fontSize: 21, lineHeight: 1.6 }}>
          {lines.slice(0, shown).map((l, i) => <div key={i} style={{ color: l.startsWith("✓") ? C.success : "#cfe9d6" }}>{l}</div>)}
        </div>
        <div style={{ width: 760, height: 26, borderRadius: "4px 4px 26px 26px", background: "linear-gradient(#cfd1d6,#9fa2a9)" }} />
        <div style={{ position: "absolute", left: 0, right: 0, top: 240, display: "flex", justifyContent: "center", opacity: interpolate(f, [95, 108], [0, 1], clamp) }}>
          <div style={{ background: "rgba(18,15,23,0.9)", color: "#fff", padding: "18px 34px", borderRadius: 22, fontWeight: 800, fontSize: 30, display: "flex", alignItems: "center", gap: 14 }}>
            <div style={{ width: 16, height: 16, borderRadius: 8, background: C.success, opacity: 0.5 + 0.5 * Math.sin(f / 4) }} />Claude Code still running
          </div>
        </div>
      </div>
      <Cursor x={cur.x} y={cur.y} press={press} />
      <Caption text="Close the lid. Agents keep going." sub="Keep Awake holds your Mac up while they work." from={10} to={150} />
    </AbsoluteFill>
  );
};
