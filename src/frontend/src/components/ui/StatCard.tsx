"use client";

import React from "react";
import Link from "next/link";
import { ArrowUpRight } from "lucide-react";

type AccentTone = "navy" | "royal" | "emerald" | "amber" | "rose";

const TONE_MAP: Record<AccentTone, string> = {
  navy: "bg-slate-100 text-[#0F2942]",
  royal: "bg-blue-50 text-[#1D4ED8]",
  emerald: "bg-emerald-50 text-[#059669]",
  amber: "bg-amber-50 text-[#D97706]",
  rose: "bg-rose-50 text-[#E11D48]",
};

export function StatCard({
  label,
  value,
  subtext,
  icon: Icon,
  tone = "royal",
  href,
  loading = false,
}: {
  label: string;
  value: string | number;
  subtext?: string;
  icon: React.ComponentType<{ className?: string }>;
  tone?: AccentTone;
  href?: string;
  loading?: boolean;
}) {
  const inner = (
    <div className="group flex h-full flex-col justify-between rounded-xl border border-[#E2E8F0] bg-white p-5 shadow-[var(--shadow-xs)] transition-all duration-150 hover:border-[#CBD5E1] hover:shadow-[var(--shadow-sm)]">
      <div className="flex items-start justify-between gap-3">
        <div
          className={`flex h-10 w-10 shrink-0 items-center justify-center rounded-lg ${TONE_MAP[tone]}`}
        >
          <Icon className="h-5 w-5" />
        </div>
        {href && (
          <ArrowUpRight className="h-4 w-4 text-slate-400 transition-transform group-hover:translate-x-0.5 group-hover:-translate-y-0.5 group-hover:text-[#1D4ED8]" />
        )}
      </div>

      <div className="mt-4">
        <p className="text-xs font-medium uppercase tracking-wide text-[#64748B]">
          {label}
        </p>
        {loading ? (
          <div className="mt-2 h-7 w-24 animate-pulse rounded-md bg-slate-100" />
        ) : (
          <p className="mt-1 text-2xl font-bold text-[#0F172A] tabular-nums">
            {value}
          </p>
        )}
        {subtext && (
          <p className="mt-1 text-xs text-[#64748B] truncate">{subtext}</p>
        )}
      </div>
    </div>
  );

  if (href) {
    return (
      <Link href={href} className="block h-full">
        {inner}
      </Link>
    );
  }
  return inner;
}
