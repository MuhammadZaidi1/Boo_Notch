import React from "react";
import { AbsoluteFill, interpolate, spring, useCurrentFrame, useVideoConfig } from "remotion";
import { C, FONT, MONO } from "../theme";
import { Caption, Cursor, MenuBar, Pill, Wallpaper, clamp, useCursorPath } from "../ui";
import { Panel } from "./Panel";

const card = (bg: string): React.CSSProperties => ({ background: bg, borderRadius: 20, padding: 18, color: C.ink, height: 392, position: "relative", overflow: "hidden" });

export const Workspace: React.FC = () => {
  const f = useCurrentFrame();
  const { fps } = useVideoConfig();
  const pop = (at: number) => spring({ frame: f - at, fps, config: { damping: 14, stiffness: 160 } });
  const stagger = (i: number) => interpolate(f, [26 + i * 6, 42 + i * 6], [0, 1], clamp);
  const checked = f > 78;
  const running = f > 104;
  const secs = running ? Math.max(0, 25 * 60 - Math.floor((f - 104) * 22)) : 25 * 60;
  const time = `${String(Math.floor(secs / 60)).padStart(2, "0")}:${String(secs % 60).padStart(2, "0")}`;
  const typed = "Lisbon trip: gate B14, board 18:05. Pack the charger.".slice(0, Math.max(0, Math.floor((f - 60) * 1.1)));
  const cur = useCursorPath([[0, 900, 300], [60, 560, 330], [78, 306, 332], [96, 640, 618], [104, 640, 618], [150, 1330, 380]]);
  const press = (at: number) => interpolate(f, [at, at + 4, at + 9], [0, 1, 0], clamp);
  const tasks = ["Finish launch deck", "Check in for Lisbon", "Call mom"];
  return (
    <AbsoluteFill>
      <Wallpaper />
      <MenuBar />
      <Panel openAt={0}>
        <div style={{ display: "grid", gridTemplateColumns: "1fr 1fr 1fr 1fr", gap: 14, fontFamily: FONT }}>
          <div style={{ ...card(C.tasks), opacity: stagger(0) }}>
            <div style={{ fontWeight: 800, fontSize: 20 }}>Today's tasks</div>
            {tasks.map((t, i) => {
              const done = i === 0 && checked;
              return (
                <div key={t} style={{ marginTop: 12, padding: "12px 12px", background: "rgba(255,255,255,0.45)", borderRadius: 12, display: "flex", gap: 10, alignItems: "center", fontWeight: 600, fontSize: 18, textDecoration: done ? "line-through" : "none", opacity: done ? 0.55 : 1 }}>
                  <div style={{ width: 22, height: 22, borderRadius: 11, border: `2.5px solid ${C.ink}`, background: done ? C.ink : "transparent", scale: String(done ? 0.9 + pop(78) * 0.15 : 1), display: "grid", placeItems: "center", color: "#fff", fontSize: 14 }}>{done ? "✓" : ""}</div>
                  {t}
                </div>
              );
            })}
          </div>
          <div style={{ display: "flex", flexDirection: "column", gap: 12, opacity: stagger(1) }}>
            <div style={{ ...card(C.focus), height: 232, color: "#fff", textAlign: "center", padding: 16 }}>
              <div style={{ fontWeight: 800, fontSize: 20, textAlign: "left" }}>Focus</div>
              <div style={{ fontFamily: MONO, fontSize: 60, fontWeight: 500, marginTop: 14, letterSpacing: -2 }}>{time}</div>
              <div style={{ opacity: 0.7, fontSize: 17 }}>{running ? "Focusing" : "Ready"}</div>
              <div style={{ margin: "14px auto 0", width: 150, padding: "9px 0", borderRadius: 999, background: running ? "rgba(255,255,255,0.25)" : "#fff", color: running ? "#fff" : C.focus, fontWeight: 800, fontSize: 19, scale: String(1 - press(96) * 0.06) }}>{running ? "Pause" : "▶ Start"}</div>
            </div>
            <div style={{ ...card("#EDE8E0"), height: 148, padding: 14 }}>
              <div style={{ fontWeight: 800, fontSize: 18 }}>Reminders</div>
              {[["Pay rent", "Today"], ["Pick up parcel", "5:00 PM"]].map(([t, d]) => (
                <div key={t} style={{ marginTop: 8, display: "flex", alignItems: "center", gap: 10, fontWeight: 600, fontSize: 16 }}>
                  <div style={{ width: 18, height: 18, borderRadius: 9, border: `2.5px solid ${C.ink}`, flexShrink: 0 }} />
                  <span style={{ flex: 1 }}>{t}</span><span style={{ fontSize: 13, color: C.ink3 }}>{d}</span>
                </div>
              ))}
            </div>
          </div>
          <div style={{ ...card(C.notepad), opacity: stagger(2) }}>
            <div style={{ fontWeight: 800, fontSize: 20 }}>Notepad</div>
            <div style={{ fontSize: 18, lineHeight: 1.45, marginTop: 12, fontWeight: 500 }}>{typed}<span style={{ opacity: f % 20 < 10 ? 1 : 0 }}>|</span></div>
          </div>
          <div style={{ ...card(C.calendar), opacity: stagger(3) }}>
            <div style={{ fontWeight: 800, fontSize: 20 }}>December 2026</div>
            <div style={{ display: "grid", gridTemplateColumns: "repeat(7,1fr)", gap: 4, marginTop: 10, fontSize: 15, textAlign: "center", fontWeight: 600 }}>
              {Array.from({ length: 21 }, (_, i) => i + 1).map((d) => (
                <div key={d} style={{ height: 26, borderRadius: 13, display: "grid", placeItems: "center", background: d === 17 ? C.ink : "transparent", color: d === 17 ? "#fff" : C.ink }}>{d}</div>
              ))}
            </div>
            <div style={{ marginTop: 12, background: C.ink, color: "#fff", borderRadius: 12, padding: "10px 12px", display: "flex", justifyContent: "space-between", alignItems: "center", fontSize: 16, fontWeight: 600 }}>
              <span>4:30 Team sync</span>
              <span style={{ background: "#fff", color: C.ink, borderRadius: 999, padding: "3px 10px", fontSize: 13, fontWeight: 800 }}>Join</span>
            </div>
          </div>
        </div>
      </Panel>
      <div style={{ position: "absolute", top: 24, right: 90, opacity: interpolate(f, [78, 84, 120, 130], [0, 1, 1, 0], clamp) }}>
        <Pill label="🔊 Pop" />
      </div>
      <Cursor x={cur.x} y={cur.y} press={Math.max(press(78), press(96))} />
      <Caption text="Everything, in one notch." sub="Tasks, focus timer, notes, calendar and usage." from={20} to={180} />
    </AbsoluteFill>
  );
};
