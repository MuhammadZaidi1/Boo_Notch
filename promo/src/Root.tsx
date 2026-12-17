import { Composition } from "remotion";
import { BooPromo } from "./BooPromo";

export const RemotionRoot: React.FC = () => (
  <Composition id="BooPromo" component={BooPromo} width={1920} height={1080} fps={30} durationInFrames={870} />
);
