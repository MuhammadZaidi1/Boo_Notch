import React from "react";
import { interpolate, spring, useCurrentFrame, useVideoConfig, Easing } from "remotion";
import { C, FONT, MONO } from "../theme";
import { Companion, NotchShape, clamp } from "../ui";

export const PANEL_W = 1180;
export const PANEL_H = 580;

const Icon: React.FC<{ d: string; active?: boolean }> = ({ d, active }) => (
  <svg width="26" height="26" viewBox="0 0 24 24" fill="none" stroke={active ? C.accent : C.text2} strokeWidth="2" strokeLinecap="round" strokeLinejoin="round"><path d={d} /></svg>
);

const Meter: React.FC<{ name: string; label: string; bars: number[]; colors: string[] }> = ({ name, label, bars, colors }) => (
  <div style={{ width: 230 }}>
    <div style={{ display: "flex", justifyContent: "space-between", fontFamily: MONO, fontSize: 15, color: C.text2, marginBottom: 6 }}>
      <span style={{ fontWeight: 700 }}>{name}</span><span>{label}</span>
    </div>
    {bars.map((b, i) => (
      <div key={i} style={{ height: 8, borderRadius: 8, background: "rgba(255,255,255,0.08)", marginBottom: 5 }}>
        <div style={{ width: `${b}%`, height: "100%", borderRadius: 8, background: colors[i] }} />
      </div>
    ))}
  </div>
);

/** The expanded notch: grows out of the top edge, header with icons, body, usage meters underneath. */
export const Panel: React.FC<{ openAt?: number; insights?: boolean; children: React.ReactNode }> = ({ openAt = 0, insights, children }) => {
  const f = useCurrentFrame();
  const { fps } = useVideoConfig();
  const p = spring({ frame: f - openAt, fps, config: { damping: 22, stiffness: 120, mass: 0.9 } });
  const w = interpolate(p, [0, 1], [240, PANEL_W], clamp);
  const h = interpolate(p, [0, 1], [36, PANEL_H], clamp);
  const content = interpolate(f, [openAt + 12, openAt + 28], [0, 1], { ...clamp, easing: Easing.out(Easing.quad) });
  return (
    <NotchShape width={w} height={h} radius={34}>
      <div style={{ position: "absolute", top: 0, left: "50%", marginLeft: -PANEL_W / 2, width: PANEL_W, height: PANEL_H, padding: "22px 24px", opacity: content, fontFamily: FONT }}>
        <div style={{ display: "flex", alignItems: "center", gap: 14, height: 46 }}>
          <Companion size={40} />
          <div>
            <div style={{ color: C.text, fontWeight: 800, fontSize: 22 }}>BOO</div>
            <div style={{ color: C.text2, fontFamily: MONO, fontSize: 13 }}>BUDDY #0042</div>
          </div>
          <div style={{ marginLeft: "auto", display: "flex", gap: 26, alignItems: "center" }}>
            <Icon active={insights} d="M4 20V10M10 20V4M16 20v-7M22 20H2" />
            <Icon d="M3 6h18v12H3zM3 10h18" />
            <Icon d="M11 5L6 9H3v6h3l5 4zM15.5 8.5a5 5 0 010 7" />
            <Icon d="M12 15a3 3 0 100-6 3 3 0 000 6zM19 12a7 7 0 00-.2-1.6l2-1.5-2-3.4-2.3 1a7 7 0 00-2.8-1.6L13 3h-4l-.7 2.9" />
            <Icon d="M6 6l12 12M18 6L6 18" />
          </div>
        </div>
        <div style={{ position: "absolute", left: 24, right: 24, top: 84, height: 392 }}>{children}</div>
        <div style={{ position: "absolute", left: 28, bottom: 20, display: "flex", gap: 28 }}>
          <Meter name="CLAUDE" label="42% · 18%" bars={[42, 18]} colors={["#5CCCA0", "#F7B547"]} />
          <Meter name="CODEX" label="27%" bars={[27]} colors={[C.accent]} />
          <Meter name="CURSOR" label="9%" bars={[9]} colors={[C.accent]} />
        </div>
      </div>
    </NotchShape>
  );
};
