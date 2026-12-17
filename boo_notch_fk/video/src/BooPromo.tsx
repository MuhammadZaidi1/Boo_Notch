import React from "react";
import { AbsoluteFill, Sequence, staticFile } from "remotion";
import { Audio } from "@remotion/media";
import { Desktop } from "./Desktop";
import { MeetWindow, Notch } from "./NotchUI";
import { Outro } from "./Outro";
import { CLICKS, T, WAYPOINTS, zoomAt } from "./timeline";
import { Caption, ClickRing, Cursor } from "./ui";
import { useCurrentFrame } from "remotion";

// Sound cues come from the same beats as the visuals: a click on every cursor press, a soft sweep for each notch motion.
const CUES: [number, string, number][] = [
  ...CLICKS.map((c): [number, string, number] => [c, "click", 0.5]),
  [T.check + 1, "pop", 0.35],
  [T.openA, "whoosh", 0.25], [T.collapseA, "whoosh", 0.2], [T.blob, "whoosh", 0.3], [T.openB, "whoosh", 0.25],
];

export const Stage: React.FC<{ zoom?: boolean; captions?: boolean }> = ({ zoom = true, captions = true }) => {
  const f = useCurrentFrame();
  return (
    <AbsoluteFill style={{ opacity: 1 - Math.min(1, Math.max(0, (f - (T.outro - 14)) / 14)) }}>
      <AbsoluteFill style={{ transformOrigin: "960px 0px", scale: String(zoom ? zoomAt(f) : 1) }}>
        <Desktop />
        <Notch />
        <MeetWindow />
        {WAYPOINTS.filter((w) => w.click !== undefined).map((w) => <ClickRing key={w.click} at={w.click!} x={w.x} y={w.y} />)}
        <Cursor />
      </AbsoluteFill>
      {captions && <>
      <Caption text="Your notch, put to work." from={24} to={124} />
      <Caption text="Tasks, focus and notes, one tap away." from={T.openA + 44} to={T.collapseA - 8} />
      <Caption text="Your timer stays in the notch." from={T.collapseA + 20} to={T.meet + 6} />
      <Caption text="Join any call in a click." from={T.blob + 16} to={T.join + 26} />
      <Caption text="See your progress." from={T.insights + 14} to={T.cup - 10} />
      <Caption text="Keep your Mac awake for as long as you need." from={T.cup + 14} to={T.collapseB - 14} />
      </>}
    </AbsoluteFill>
  );
};

export const BooPromo: React.FC = () => (
  <AbsoluteFill style={{ background: "#000" }}>
    <Audio src={staticFile("music.mp3")} volume={0.15} />
    {CUES.map(([frame, file, vol]) => (
      <Sequence key={`${frame}-${file}`} from={frame} durationInFrames={30}><Audio src={staticFile(`${file}.wav`)} volume={vol} /></Sequence>
    ))}
    <Stage />
    <Sequence from={T.outro} durationInFrames={T.end - T.outro}><Outro /></Sequence>
  </AbsoluteFill>
);

