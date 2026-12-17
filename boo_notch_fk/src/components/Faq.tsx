import { Plus } from "lucide-react";
import type { ReactNode } from "react";

export type FaqItem = { q: string; a: ReactNode };

// Native <details>: keyboard and screen-reader support for free, no client JS.
export function Faq({ items }: { items: FaqItem[] }) {
  return (
    <div className="divide-y divide-black/10 border-y border-black/10">
      {items.map(({ q, a }) => (
        <details key={q} className="group py-5">
          <summary className="flex cursor-pointer list-none items-center justify-between gap-6 text-left text-[17px] font-medium text-ink [&::-webkit-details-marker]:hidden">
            {q}
            <Plus className="size-5 shrink-0 text-muted transition-transform duration-200 group-open:rotate-45" aria-hidden />
          </summary>
          <div className="mt-3 max-w-2xl text-[15px] leading-relaxed text-muted">{a}</div>
        </details>
      ))}
    </div>
  );
}
