import React from "react";
import { AbsoluteFill, interpolate, useCurrentFrame } from "remotion";
import { C, FONT } from "../theme";
import { Caption, MenuBar, Wallpaper, clamp } from "../ui";
import { Panel } from "./Panel";

const days = [["Thu", 5, 5, 3], ["Fri", 6, 6, 5], ["Sat", 7, 4, 3], ["Sun", 8, 7, 6], ["Mon", 9, 6, 5], ["Tue", 10, 8, 7], ["Wed", 11, 6, 3]] as const;

export const Insights: React.FC = () => {
  const f = useCurrentFrame();
  const stat = (icon: string, label: string, value: string) => (
    <div style={{ display: "flex", justifyContent: "space-between", fontSize: 19, fontWeight: 600, padding: "5px 0" }}><span>{icon}  {label}</span><span style={{ fontWeight: 800 }}>{value}</span></div>
  );
  const count = Math.round(interpolate(f, [20, 60], [0, 33], clamp));
  return (
    <AbsoluteFill>
      <Wallpaper />
      <MenuBar />
      <Panel openAt={0} insights>
        <div style={{ display: "flex", gap: 14, height: 392, fontFamily: FONT }}>
          <div style={{ width: 300, background: C.tasks, borderRadius: 20, padding: 20, color: C.ink }}>
            <div style={{ fontWeight: 800, fontSize: 22 }}>Momentum is building</div>
            <div style={{ fontWeight: 600, fontSize: 16, marginTop: 14 }}>Last 7 days</div>
            <div style={{ fontWeight: 800, fontSize: 64, lineHeight: 1.05 }}>{count}</div>
            <div style={{ fontWeight: 600, fontSize: 16 }}>Tasks completed</div>
            <div style={{ height: 8, borderRadius: 8, background: "rgba(0,0,0,0.15)", margin: "10px 0 4px" }}><div style={{ width: `${interpolate(f, [20, 70], [0, 78], clamp)}%`, height: "100%", borderRadius: 8, background: C.ink }} /></div>
            <div style={{ fontSize: 14, color: C.ink2, marginBottom: 12 }}>of 42 planned</div>
            {stat("⏱", "Focus time", "7h 50m")}
            {stat("📅", "Active days", "7 of 7")}
            {stat("🔥", "Streak", "12 days")}
            {stat("☀️", "Best hours", "10 AM – 12 PM")}
          </div>
          <div style={{ flex: 1, background: "#B3A8D9", borderRadius: 20, padding: 20, color: C.ink, display: "flex", flexDirection: "column" }}>
            <div style={{ display: "flex", justifyContent: "space-between", fontWeight: 700, fontSize: 17 }}>
              <div style={{ display: "flex", gap: 4, background: "rgba(0,0,0,0.12)", borderRadius: 10, padding: 3 }}>
                <span style={{ background: "#fff", borderRadius: 8, padding: "4px 18px" }}>Tasks</span><span style={{ padding: "4px 18px" }}>Focus</span>
              </div>
              <span>5 Dec – 11 Dec</span>
            </div>
            <div style={{ flex: 1, display: "flex", alignItems: "flex-end", gap: 22, marginTop: 14 }}>
              {days.map(([d, n, planned, done], i) => {
                const g = interpolate(f, [24 + i * 5, 50 + i * 5], [0, 1], clamp);
                return (
                  <div key={d} style={{ flex: 1, textAlign: "center", fontWeight: 700, fontSize: 16 }}>
                    <div style={{ height: 210, position: "relative" }}>
                      <div style={{ position: "absolute", bottom: 0, width: "100%", height: (planned / 8) * 210 * g, borderRadius: 7, background: "rgba(23,25,28,0.22)" }} />
                      <div style={{ position: "absolute", bottom: 0, width: "100%", height: (done / 8) * 210 * g, borderRadius: 7, background: C.ink }} />
                    </div>
                    <div style={{ marginTop: 8 }}>{d}</div><div style={{ fontSize: 14, color: C.ink3 }}>{n}</div>
                  </div>
                );
              })}
            </div>
          </div>
        </div>
      </Panel>
      <Caption text="See your progress." sub="Insights, streaks and your best focus hours." from={16} to={120} />
    </AbsoluteFill>
  );
};
