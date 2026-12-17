import { Composition } from "remotion";
import { BooPromo } from "./BooPromo";
import { FPS, T } from "./timeline";

export const RemotionRoot: React.FC = () => (
  <Composition id="BooPromo" component={BooPromo} width={1920} height={1080} fps={FPS} durationInFrames={T.end} />
);
