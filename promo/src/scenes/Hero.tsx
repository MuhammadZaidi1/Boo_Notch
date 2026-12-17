import React from "react";
import { AbsoluteFill, interpolate, useCurrentFrame } from "remotion";
import { FONT } from "../theme";
import { Companion, Cursor, MenuBar, NotchShape, Wallpaper, clamp, useCursorPath } from "../ui";

export const Hero: React.FC = () => {
  const f = useCurrentFrame();
  const hop = Math.abs(Math.sin((f / 45) * Math.PI)) * 46;
  const cur = useCursorPath([[0, 1250, 620], [80, 1010, 50], [130, 962, 22]]);
  const title = interpolate(f, [8, 32, 100, 120], [0, 1, 1, 0], clamp);
  const wiggle = interpolate(f, [86, 94, 102, 110], [0, 1, -1, 0], clamp);
  return (
    <AbsoluteFill>
      <Wallpaper />
      <MenuBar />
      <NotchShape width={260} height={34} radius={14} style={{ translate: `${wiggle * 3}px 0` }}>
        <div style={{ position: "absolute", left: "50%", top: 6, marginLeft: -11 }}><Companion size={22} /></div>
      </NotchShape>
      <div style={{ position: "absolute", left: 0, right: 0, top: 330, textAlign: "center", fontFamily: FONT, color: "#fff", opacity: title, translate: `0 ${(1 - title) * 24}px` }}>
        <div style={{ fontSize: 190, fontWeight: 900, letterSpacing: -6, textShadow: "0 10px 50px rgba(0,0,0,0.4)" }}>BOO</div>
        <div style={{ fontSize: 56, fontWeight: 500, marginTop: -6, textShadow: "0 4px 24px rgba(0,0,0,0.4)" }}>Your notch, alive.</div>
      </div>
      <div style={{ position: "absolute", left: 300, bottom: 150 - hop * 0 + 0, translate: `0 ${-hop}px` }}>
        <div style={{ position: "absolute", left: 20, bottom: -26, width: 100, height: 22, borderRadius: "50%", background: "rgba(0,0,0,0.25)", scale: String(1 - hop / 200) }} />
        <Companion size={140} glow />
      </div>
      <Cursor x={cur.x} y={cur.y} />
    </AbsoluteFill>
  );
};
