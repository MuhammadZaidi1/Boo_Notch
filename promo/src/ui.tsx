import React from "react";
import { AbsoluteFill, Easing, interpolate, spring, useCurrentFrame, useVideoConfig } from "remotion";
import { C, FONT, MONO } from "./theme";

export const clamp = { extrapolateLeft: "clamp", extrapolateRight: "clamp" } as const;

/** Soft blue/orange swirl wallpaper, drifting slowly. */
export const Wallpaper: React.FC = () => {
  const f = useCurrentFrame();
  const d = f * 0.15;
  return (
    <AbsoluteFill
      style={{
        background: `
          radial-gradient(900px 600px at ${25 + d * 0.1}% ${85 - d * 0.05}%, #f4a640 0%, transparent 60%),
          radial-gradient(1100px 700px at ${85 - d * 0.1}% 20%, #e8c27a 0%, transparent 55%),
          radial-gradient(1200px 800px at 40% 40%, #3f86c4 0%, transparent 65%),
          radial-gradient(900px 700px at 10% 10%, #1f5f9c 0%, transparent 60%),
          linear-gradient(160deg, #2a6fb0, #1d4f86)`,
      }}
    >
      <AbsoluteFill style={{ background: "radial-gradient(ellipse at 50% 120%, rgba(255,120,150,0.55), transparent 55%)" }} />
    </AbsoluteFill>
  );
};

export const MenuBar: React.FC = () => (
  <div style={{ position: "absolute", top: 0, left: 0, right: 0, height: 34, display: "flex", alignItems: "center", gap: 26, padding: "0 28px", fontFamily: FONT, fontSize: 17, color: "rgba(255,255,255,0.92)", fontWeight: 600, background: "rgba(0,0,0,0.12)" }}>
    <span></span><span>Finder</span><span style={{ fontWeight: 400 }}>File</span><span style={{ fontWeight: 400 }}>Edit</span><span style={{ fontWeight: 400 }}>View</span><span style={{ fontWeight: 400 }}>Go</span>
    <span style={{ marginLeft: "auto", fontWeight: 400 }}>Thu 17 Dec  4:15 PM</span>
  </div>
);

/** Notch body: flat top flush with the screen, rounded bottom, no border, fine grain. */
export const NotchShape: React.FC<{ width: number; height: number; radius?: number; children?: React.ReactNode; style?: React.CSSProperties }> = ({ width, height, radius = 18, children, style }) => (
  <div style={{ position: "absolute", top: 0, left: "50%", marginLeft: -width / 2, width, height, borderRadius: `0 0 ${radius}px ${radius}px`, background: C.panel, overflow: "hidden", ...style }}>
    <div style={{ position: "absolute", inset: 0, opacity: 0.5, backgroundImage: "radial-gradient(rgba(255,255,255,0.09) 1px, transparent 1.2px)", backgroundSize: "5px 5px" }} />
    {children}
  </div>
);

/** The BOO buddy: rounded tan square with two dot eyes and a flat mouth. */
export const Companion: React.FC<{ size: number; blink?: boolean; glow?: boolean }> = ({ size, blink = true, glow }) => {
  const f = useCurrentFrame();
  const phase = f % 110;
  const eyeH = blink && phase > 100 ? 1.5 : 11;
  return (
    <div style={{ width: size, height: size, borderRadius: size * 0.24, background: "linear-gradient(160deg,#f1dba6,#c9aa6a)", boxShadow: glow ? "0 0 0 3px rgba(255,255,255,0.18), 0 0 30px rgba(240,210,150,0.5)" : "inset 0 0 0 2px rgba(255,255,255,0.35)", position: "relative", flexShrink: 0 }}>
      <svg viewBox="0 0 100 100" width={size} height={size} style={{ position: "absolute", inset: 0 }}>
        <ellipse cx="33" cy="44" rx="6" ry={eyeH / 2 + 2} fill="#2a2520" />
        <ellipse cx="67" cy="44" rx="6" ry={eyeH / 2 + 2} fill="#2a2520" />
        <rect x="41" y="63" width="18" height="5" rx="2.5" fill="#2a2520" />
      </svg>
    </div>
  );
};

export const Cursor: React.FC<{ x: number; y: number; press?: number }> = ({ x, y, press = 0 }) => (
  <svg width="38" height="38" viewBox="0 0 24 24" style={{ position: "absolute", left: x, top: y, scale: String(1 - press * 0.15), filter: "drop-shadow(0 3px 5px rgba(0,0,0,0.4))", zIndex: 50 }}>
    <path d="M4 2 L4 19 L8.5 15 L11.5 21.5 L14 20.4 L11 14 L17 14 Z" fill="#fff" stroke="#000" strokeWidth="1.2" strokeLinejoin="round" />
  </svg>
);

/** Moves through [frame, x, y] keyframes. */
export const useCursorPath = (pts: [number, number, number][]) => {
  const f = useCurrentFrame();
  const fr = pts.map((p) => p[0]);
  const e = Easing.bezier(0.45, 0, 0.2, 1);
  return {
    x: interpolate(f, fr, pts.map((p) => p[1]), { ...clamp, easing: e }),
    y: interpolate(f, fr, pts.map((p) => p[2]), { ...clamp, easing: e }),
  };
};

export const Caption: React.FC<{ text: string; sub?: string; from?: number; to?: number }> = ({ text, sub, from = 0, to = 9999 }) => {
  const f = useCurrentFrame();
  const { fps } = useVideoConfig();
  const inn = spring({ frame: f - from, fps, config: { damping: 200 } });
  const out = interpolate(f, [to - 10, to], [1, 0], clamp);
  return (
    <div style={{ position: "absolute", left: 0, right: 0, bottom: 110, display: "flex", flexDirection: "column", alignItems: "center", opacity: inn * out, translate: `0 ${(1 - inn) * 30}px` }}>
      <div style={{ fontFamily: FONT, fontWeight: 800, fontSize: 96, letterSpacing: -2, color: "#fff", textShadow: "0 6px 30px rgba(0,0,0,0.45)" }}>{text}</div>
      {sub ? <div style={{ fontFamily: FONT, fontWeight: 500, fontSize: 44, color: "rgba(255,255,255,0.88)", marginTop: 8, textShadow: "0 4px 20px rgba(0,0,0,0.4)" }}>{sub}</div> : null}
    </div>
  );
};

export const Pill: React.FC<{ label: string; bg?: string; color?: string; size?: number }> = ({ label, bg = "rgba(255,255,255,0.18)", color = "#fff", size = 34 }) => (
  <div style={{ fontFamily: FONT, fontWeight: 700, fontSize: size, color, background: bg, padding: "10px 26px", borderRadius: 999, backdropFilter: "blur(12px)" }}>{label}</div>
);

export const mono = (size: number): React.CSSProperties => ({ fontFamily: MONO, fontSize: size });
