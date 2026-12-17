"use client";

import { Menu } from "lucide-react";
import Link from "next/link";
import { useEffect, useState } from "react";
import { SITE } from "@/lib/site";
import { ButtonLink, Companion } from "./ui";

const LINKS = [
  { href: "/#features", label: "Features" },
  { href: "/#pricing", label: "Pricing" },
  { href: SITE.compare, label: "Compare" },
  { href: SITE.repo, label: "GitHub" },
];

// Full-width bar at the top of the page; after a little scroll it narrows into a centred pill.
export function Nav() {
  const [pill, setPill] = useState(false);
  useEffect(() => {
    const on = () => setPill(window.scrollY > 24);
    on();
    window.addEventListener("scroll", on, { passive: true });
    return () => window.removeEventListener("scroll", on);
  }, []);

  return (
    <>
      <div className="h-16" aria-hidden />
      <header className="pointer-events-none fixed inset-x-0 top-0 z-40 flex justify-center">
        <nav
          aria-label="Main"
          className={`pointer-events-auto flex items-center justify-between border bg-white/80 px-5 backdrop-blur-md transition-[width,margin,height,border-radius,box-shadow,border-color] duration-300 ease-[cubic-bezier(0.32,0.72,0,1)] motion-reduce:transition-none ${
            pill
              ? "mt-3 h-14 w-[92%] rounded-[28px] border-black/10 shadow-[0_8px_30px_-12px_rgba(0,0,0,0.25)] md:w-[76%]"
              : "mt-0 h-16 w-full rounded-none border-transparent border-b-black/[0.06] shadow-none"
          }`}
        >
          <Link href="/" className="flex items-center gap-2.5 text-[17px] font-semibold tracking-tight">
            <Companion size={26} />
            Boo Notch
          </Link>
          <ul className="hidden items-center gap-8 text-[14px] text-ink md:flex">
            {LINKS.map((l) => (
              <li key={l.label}><Link href={l.href} className="transition-colors hover:text-muted">{l.label}</Link></li>
            ))}
          </ul>
          <div className="flex items-center gap-2">
            <ButtonLink href={SITE.download} className="h-9 px-4 text-[14px]">Download</ButtonLink>
            <details className="relative md:hidden">
              <summary aria-label="Menu" className="grid size-9 cursor-pointer list-none place-items-center rounded-full hover:bg-black/5 [&::-webkit-details-marker]:hidden">
                <Menu className="size-5" />
              </summary>
              <ul className="absolute right-0 top-11 w-48 rounded-2xl border border-black/10 bg-white p-2 shadow-lg">
                {LINKS.map((l) => (
                  <li key={l.label}><Link href={l.href} className="block rounded-xl px-3 py-2 text-[15px] hover:bg-black/5">{l.label}</Link></li>
                ))}
              </ul>
            </details>
          </div>
        </nav>
      </header>
    </>
  );
}
