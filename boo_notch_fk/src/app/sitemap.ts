import type { MetadataRoute } from "next";
import { SITE } from "@/lib/site";

export default function sitemap(): MetadataRoute.Sitemap {
  return ["", SITE.compare].map((p) => ({ url: `${SITE.url}${p}` }));
}
