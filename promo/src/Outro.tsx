import React from "react";
import { AbsoluteFill, interpolate, useCurrentFrame } from "remotion";
import { FONT } from "./theme";
import { Companion, clamp } from "./ui";

export const Outro: React.FC = () => {
  const f = useCurrentFrame(); // already local to its Sequence
  const a = (s: number) => interpolate(f, [s, s + 18], [0, 1], clamp);
  return (
    <AbsoluteFill style={{ background: "#120F17", alignItems: "center", justifyContent: "center", fontFamily: FONT, opacity: interpolate(f, [0, 14], [0, 1], clamp) }}>
      <div style={{ opacity: a(4), translate: `0 ${(1 - a(4)) * 12}px` }}><Companion size={150} glow /></div>
      <div style={{ color: "#fff", fontSize: 150, fontWeight: 800, letterSpacing: -5, marginTop: 28, opacity: a(14) }}>BOO</div>
      <div style={{ color: "rgba(255,255,255,0.75)", fontSize: 46, fontWeight: 500, marginTop: 4, opacity: a(26) }}>Focus, tasks and meetings. Right in your notch.</div>
    </AbsoluteFill>
  );
};
