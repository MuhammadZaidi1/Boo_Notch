import type { MetadataRoute } from "next";
import { SITE } from "@/lib/site";

export default function sitemap(): MetadataRoute.Sitemap {
  return ["", SITE.compare, SITE.changelog].map((p) => ({ url: `${SITE.url}${p}` }));
}
