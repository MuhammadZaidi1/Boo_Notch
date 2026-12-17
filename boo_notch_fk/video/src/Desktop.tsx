import React from "react";
import { AbsoluteFill } from "remotion";
import { FONT, MONO } from "./theme";

/** A calm, believable desktop: muted wallpaper, menu bar, and a code editor left open behind the notch. */
export const Desktop: React.FC = () => (
  <AbsoluteFill style={{ background: "linear-gradient(165deg,#1d3550 0%,#24415f 45%,#2c4a68 70%,#3a5573 100%)" }}>
    <AbsoluteFill style={{ background: "radial-gradient(1400px 800px at 70% 100%, rgba(120,150,190,0.35), transparent 60%)" }} />
    <div style={{ position: "absolute", left: 150, top: 120, width: 1020, height: 760, borderRadius: 14, background: "#1a1d23", boxShadow: "0 40px 100px rgba(0,0,0,0.45)", overflow: "hidden", fontFamily: MONO, opacity: 0.96 }}>
      <div style={{ height: 38, background: "#242830", display: "flex", alignItems: "center", gap: 8, padding: "0 14px" }}>
        {["#ff5f57", "#febc2e", "#28c840"].map((c) => <div key={c} style={{ width: 12, height: 12, borderRadius: 6, background: c }} />)}
        <span style={{ marginLeft: 16, color: "#8b93a1", fontSize: 14 }}>launch.ts: acme-app</span>
      </div>
      <div style={{ padding: "22px 28px", fontSize: 17, lineHeight: 1.75, color: "#7d8696" }}>
        {[
          ["import", " { ship } ", "from", ' "./release"'],
          ["", "", "", ""],
          ["export", " async function ", "launch", "() {"],
          ["  const", " plan = ", "await", " loadPlan()"],
          ["  for", " (const step ", "of", " plan.steps) {"],
          ["    await", " step.", "run", "()"],
          ["  }", "", "", ""],
          ["  return", " ship(plan)", "", ""],
          ["}", "", "", ""],
        ].map((l, i) => (
          <div key={i}><span style={{ color: "#c792ea" }}>{l[0]}</span><span>{l[1]}</span><span style={{ color: "#82aaff" }}>{l[2]}</span><span>{l[3]}</span></div>
        ))}
      </div>
    </div>
    <div style={{ position: "absolute", top: 0, left: 0, right: 0, height: 34, display: "flex", alignItems: "center", gap: 26, padding: "0 28px", fontFamily: FONT, fontSize: 16, color: "rgba(255,255,255,0.9)", fontWeight: 600, background: "rgba(10,18,30,0.35)" }}>
      <span>Code</span><span style={{ fontWeight: 400 }}>File</span><span style={{ fontWeight: 400 }}>Edit</span><span style={{ fontWeight: 400 }}>View</span><span style={{ fontWeight: 400 }}>Go</span>
      <span style={{ marginLeft: "auto", fontWeight: 400 }}>Thu 17 Dec  4:25 PM</span>
    </div>
  </AbsoluteFill>
);
