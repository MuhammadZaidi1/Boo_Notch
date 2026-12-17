import { AbsoluteFill, Sequence, staticFile } from "remotion";
import { Audio } from "@remotion/media";
import { Hero } from "./scenes/Hero";
import { Workspace } from "./scenes/Workspace";
import { Meeting } from "./scenes/Meeting";
import { Insights } from "./scenes/Insights";
import { KeepAwake } from "./scenes/KeepAwake";
import { Outro } from "./scenes/Outro";

// [global frame, sound, volume]: soft clicks that land on each cursor press and motion beat.
const CUES: [number, string, number][] = [
  [128, "whoosh", 0.25], [150, "whoosh", 0.3], [228, "click", 0.5], [229, "pop", 0.35], [246, "click", 0.5],
  [352, "whoosh", 0.3], [426, "click", 0.5], [492, "whoosh", 0.25], [640, "click", 0.5], [700, "thud", 0.4], [762, "pop", 0.3],
];

export const BooPromo: React.FC = () => (
  <AbsoluteFill style={{ background: "#000" }}>
    <Audio src={staticFile("music.mp3")} volume={0.16} />
    {CUES.map(([frame, file, vol]) => (
      <Sequence key={`${frame}-${file}`} from={frame} durationInFrames={30}>
        <Audio src={staticFile(`${file}.wav`)} volume={vol} />
      </Sequence>
    ))}
    <Sequence name="Hero" from={0} durationInFrames={150}><Hero /></Sequence>
    <Sequence name="Workspace" from={150} durationInFrames={190}><Workspace /></Sequence>
    <Sequence name="Meeting" from={340} durationInFrames={150}><Meeting /></Sequence>
    <Sequence name="Insights" from={490} durationInFrames={120}><Insights /></Sequence>
    <Sequence name="KeepAwake" from={610} durationInFrames={150}><KeepAwake /></Sequence>
    <Sequence name="Outro" from={760} durationInFrames={110}><Outro /></Sequence>
  </AbsoluteFill>
);
