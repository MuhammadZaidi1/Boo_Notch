import React from "react";
import { AbsoluteFill, Sequence } from "remotion";
import { Stage } from "./BooPromo";
import { T } from "./timeline";

// A feature clip: the same stage and cursor script as the promo, cropped to the notch area, no camera zoom, no captions.
export const CLIP = { w: 1344, h: 756, x: 288 };
export const CLIPS = [
  { id: "focus", from: T.openA - 24, to: T.collapseA + 20 },
  { id: "meeting", from: T.meet - 30, to: T.meetClose + 40 },
  { id: "insights", from: T.openB - 24, to: T.cup - 6 },
  { id: "awake", from: T.cup - 24, to: T.collapseB + 20 },
];

export const Clip: React.FC<{ from: number }> = ({ from }) => (
  <AbsoluteFill style={{ background: "#000" }}>
    <div style={{ position: "absolute", left: -CLIP.x, top: 0, width: 1920, height: 1080 }}>
      <Sequence from={-from}><Stage zoom={false} captions={false} /></Sequence>
    </div>
  </AbsoluteFill>
);
