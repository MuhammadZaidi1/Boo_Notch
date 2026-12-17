import { Composition, Still } from "remotion";
import { BooPromo } from "./BooPromo";
import { CLIP, CLIPS, Clip } from "./Clip";
import { FPS, T } from "./timeline";
import { MUSIC_FRAMES, MusicClip } from "./MusicClip";

const STILLS = [["open", 270], ["insights", 860], ["awake", 1040], ["meet", 600]] as const;

export const RemotionRoot: React.FC = () => (
  <>
    <Composition id="BooPromo" component={BooPromo} width={1920} height={1080} fps={FPS} durationInFrames={T.end} />
    {CLIPS.map((c) => <Composition key={c.id} id={`Clip-${c.id}`} component={Clip} defaultProps={{ from: c.from }} width={CLIP.w} height={CLIP.h} fps={FPS} durationInFrames={c.to - c.from} />)}
    <Composition id="Clip-music" component={MusicClip} width={CLIP.w} height={CLIP.h} fps={FPS} durationInFrames={MUSIC_FRAMES} />
    <Still id="Frame-music" component={MusicClip} width={CLIP.w} height={CLIP.h} />
    {STILLS.map(([id, from]) => <Still key={id} id={`Frame-${id}`} component={Clip} defaultProps={{ from }} width={CLIP.w} height={CLIP.h} />)}
  </>
);
