import Image from "next/image";

type Props = { src?: string; poster: string; alt: string; priority?: boolean; className?: string };

// Looping, muted clip rendered with Remotion from the app's own UI. Still image when the visitor prefers less motion.
export function Demo({ src, poster, alt, priority, className = "" }: Props) {
  return (
    <div className={`relative overflow-hidden rounded-2xl bg-[#0b0910] ${className}`}>
      {src ? (
        <video className="size-full object-cover motion-reduce:hidden" src={src} poster={poster} autoPlay muted loop playsInline preload={priority ? "auto" : "none"} aria-label={alt} />
      ) : null}
      <Image src={poster} alt={alt} width={1344} height={756} priority={priority} className={`size-full object-cover ${src ? "hidden motion-reduce:block" : ""}`} />
    </div>
  );
}
