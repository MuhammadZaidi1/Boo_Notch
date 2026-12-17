import React from "react";
import { AbsoluteFill, Easing, interpolate, useCurrentFrame } from "remotion";
import { C, FONT, MONO } from "./theme";
import { T } from "./timeline";
import { clamp } from "./ui";

const LINES = ["$ claude", "● Reading src/launch.ts", "● Editing 3 files", "● Running tests", "✓ 42 passed", "● Opening pull request", "✓ Done. Waiting for review"];

export const Laptop: React.FC = () => {
  const f = useCurrentFrame(); // already local to its Sequence
  const lidAt = T.lid - T.laptop;
  const lid = interpolate(f, [lidAt, lidAt + 36], [0, 1], { ...clamp, easing: Easing.bezier(0.4, 0, 0.2, 1) });
  const o = interpolate(f, [0, 16, T.outro - T.laptop - 14, T.outro - T.laptop], [0, 1, 1, 0], clamp);
  const shown = Math.min(LINES.length, Math.floor(Math.max(0, f - 14) / 14));
  const badge = interpolate(f, [lidAt + 40, lidAt + 54], [0, 1], clamp);
  return (
    <AbsoluteFill style={{ opacity: o, background: "linear-gradient(165deg,#10151d,#1a2230)", alignItems: "center", justifyContent: "center", fontFamily: FONT }}>
      <div style={{ position: "relative", width: 900, marginTop: -60 }}>
        <div style={{ transformOrigin: "50% 100%", scale: `1 ${1 - lid * 0.96}`, width: 760, height: 470, margin: "0 auto", borderRadius: "20px 20px 6px 6px", background: "#0c0e12", border: "10px solid #2a2c33", boxSizing: "border-box", overflow: "hidden", padding: 22, fontFamily: MONO, fontSize: 22, lineHeight: 1.65, color: "#cfe9d6" }}>
          <div style={{ opacity: 1 - Math.min(1, lid * 2.5) }}>{LINES.slice(0, shown).map((l, i) => <div key={i} style={{ color: l.startsWith("✓") ? C.success : "#cfe9d6" }}>{l}</div>)}</div>
        </div>
        <div style={{ width: 900, height: 24, borderRadius: "4px 4px 24px 24px", background: "linear-gradient(#d3d5da,#a2a5ac)" }} />
        <div style={{ position: "absolute", left: 0, right: 0, top: 200, display: "flex", justifyContent: "center", opacity: badge, translate: `0 ${(1 - badge) * 10}px` }}>
          <div style={{ background: "rgba(18,15,23,0.92)", color: "#fff", padding: "16px 30px", borderRadius: 18, fontWeight: 700, fontSize: 28, display: "flex", alignItems: "center", gap: 14 }}>
            <div style={{ width: 14, height: 14, borderRadius: 7, background: C.success, opacity: 0.55 + 0.45 * Math.sin(f / 5) }} />Claude Code is still running
          </div>
        </div>
      </div>
    </AbsoluteFill>
  );
};
