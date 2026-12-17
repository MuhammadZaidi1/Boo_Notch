import React from "react";
import { AbsoluteFill, interpolate, spring, useCurrentFrame, useVideoConfig } from "remotion";
import { FONT } from "../theme";
import { Companion, Pill, clamp } from "../ui";

export const Outro: React.FC = () => {
  const f = useCurrentFrame();
  const { fps } = useVideoConfig();
  const s = spring({ frame: f, fps, config: { damping: 12, stiffness: 110 } });
  const hop = Math.abs(Math.sin((f / 40) * Math.PI)) * 30;
  const chips = ["Focus timer", "Tasks", "Calendar", "Insights", "Keep Awake", "Usage meters"];
  return (
    <AbsoluteFill style={{ background: "radial-gradient(ellipse at 50% 30%, #2a2140, #120F17 70%)", alignItems: "center", justifyContent: "center", fontFamily: FONT }}>
      <div style={{ scale: String(s), translate: `0 ${-hop}px` }}><Companion size={220} glow /></div>
      <div style={{ color: "#fff", fontSize: 180, fontWeight: 900, letterSpacing: -6, marginTop: 30, opacity: interpolate(f, [8, 24], [0, 1], clamp) }}>BOO</div>
      <div style={{ color: "rgba(255,255,255,0.85)", fontSize: 56, fontWeight: 500, opacity: interpolate(f, [18, 34], [0, 1], clamp) }}>Your notch, alive.</div>
      <div style={{ display: "flex", gap: 14, marginTop: 40, opacity: interpolate(f, [34, 50], [0, 1], clamp) }}>{chips.map((c) => <Pill key={c} label={c} size={28} />)}</div>
    </AbsoluteFill>
  );
};
