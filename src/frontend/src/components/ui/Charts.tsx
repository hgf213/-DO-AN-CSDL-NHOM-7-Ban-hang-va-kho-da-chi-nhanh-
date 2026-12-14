"use client";

import React, { useState } from "react";
import { formatVnd } from "@/utils/format";

export interface TrendPoint {
  label: string;
  value: number;
  subLabel?: string;
}

export function RevenueTrendChart({
  data,
  height = 220,
}: {
  data: TrendPoint[];
  height?: number;
}) {
  const [hoveredIdx, setHoveredIdx] = useState<number | null>(null);

  if (data.length === 0) {
    return (
      <div className="flex h-48 items-center justify-center rounded-lg border border-dashed border-[#E2E8F0] bg-[#F8FAFC] text-sm text-[#64748B]">
        Chưa có dữ liệu doanh thu trong khoảng thời gian đã chọn.
      </div>
    );
  }

  const width = 640;
  const padLeft = 56;
  const padRight = 20;
  const padTop = 18;
  const padBottom = 32;
  const chartW = width - padLeft - padRight;
  const chartH = height - padTop - padBottom;

  const maxVal = Math.max(...data.map((d) => d.value), 4);
  const gridTicks = [0, 0.25, 0.5, 0.75, 1];

  const points = data.map((d, i) => {
    const x =
      data.length === 1
        ? padLeft + chartW / 2
        : padLeft + (i / (data.length - 1)) * chartW;
    const y = padTop + chartH - (d.value / maxVal) * chartH;
    return { x, y, ...d };
  });

  const linePath = points
    .map((p, i) => `${i === 0 ? "M" : "L"} ${p.x.toFixed(1)} ${p.y.toFixed(1)}`)
    .join(" ");

  const areaPath =
    points.length > 0
      ? `${linePath} L ${points[points.length - 1].x.toFixed(1)} ${(
          padTop + chartH
        ).toFixed(1)} L ${points[0].x.toFixed(1)} ${(padTop + chartH).toFixed(
          1
        )} Z`
      : "";

  const activePoint = hoveredIdx !== null ? points[hoveredIdx] : null;

  return (
    <div className="relative w-full">
      <div className="mb-2 flex items-center justify-between text-xs text-[#64748B]">
        <span>Đơn vị: VNĐ</span>
        {activePoint && (
          <span className="font-medium text-[#0F172A] tabular-nums">
            {activePoint.label}: {formatVnd(activePoint.value)}
          </span>
        )}
      </div>
      <div className="w-full overflow-x-auto">
        <svg
          viewBox={`0 0 ${width} ${height}`}
          className="w-full min-w-[360px] h-auto"
          role="img"
          aria-label="Biểu đồ xu hướng doanh thu theo thời gian"
        >
          {gridTicks.map((ratio) => {
            const y = padTop + chartH - ratio * chartH;
            const tickVal = Math.round(maxVal * ratio);
            return (
              <g key={ratio}>
                <line
                  x1={padLeft}
                  y1={y}
                  x2={width - padRight}
                  y2={y}
                  stroke="#E2E8F0"
                  strokeDasharray="3 3"
                />
                <text
                  x={padLeft - 8}
                  y={y + 4}
                  textAnchor="end"
                  className="fill-[#64748B] text-[10px] tabular-nums"
                >
                  {tickVal >= 1_000_000
                    ? `${(tickVal / 1_000_000).toFixed(1)}M`
                    : tickVal >= 1_000
                    ? `${Math.round(tickVal / 1_000)}K`
                    : tickVal}
                </text>
              </g>
            );
          })}

          {points.length > 1 && (
            <path d={areaPath} fill="#1D4ED8" fillOpacity="0.10" />
          )}

          {points.length > 1 && (
            <path
              d={linePath}
              fill="none"
              stroke="#1D4ED8"
              strokeWidth="2.5"
              strokeLinejoin="round"
              strokeLinecap="round"
            />
          )}

          {points.map((p, idx) => {
            const isHovered = hoveredIdx === idx;
            return (
              <g key={`${p.label}-${idx}`}>
                <circle
                  cx={p.x}
                  cy={p.y}
                  r={isHovered ? 6 : 4}
                  fill={isHovered ? "#0F2942" : "#1D4ED8"}
                  stroke="#FFFFFF"
                  strokeWidth="2"
                  className="cursor-pointer transition-all"
                  onMouseEnter={() => setHoveredIdx(idx)}
                  onMouseLeave={() => setHoveredIdx(null)}
                  onFocus={() => setHoveredIdx(idx)}
                  onBlur={() => setHoveredIdx(null)}
                  tabIndex={0}
                />
                {(points.length <= 8 ||
                  idx === 0 ||
                  idx === points.length - 1 ||
                  idx % Math.ceil(points.length / 6) === 0) && (
                  <text
                    x={p.x}
                    y={height - 8}
                    textAnchor="middle"
                    className="fill-[#64748B] text-[10px]"
                  >
                    {p.label}
                  </text>
                )}
              </g>
            );
          })}
        </svg>
      </div>
    </div>
  );
}

export interface BarDatum {
  label: string;
  value: number;
  secondaryLabel?: string;
}

export function HorizontalBarChart({
  data,
  valueFormatter = formatVnd,
  accentColor = "#1D4ED8",
}: {
  data: BarDatum[];
  valueFormatter?: (v: number) => string;
  accentColor?: string;
}) {
  if (data.length === 0) {
    return (
      <div className="flex h-48 items-center justify-center rounded-lg border border-dashed border-[#E2E8F0] bg-[#F8FAFC] text-sm text-[#64748B]">
        Chưa có dữ liệu so sánh.
      </div>
    );
  }

  const sorted = [...data].sort((a, b) => b.value - a.value);
  const maxVal = Math.max(...sorted.map((d) => d.value), 1);

  return (
    <div className="space-y-3.5">
      {sorted.map((item) => {
        const pct = Math.max(3, Math.round((item.value / maxVal) * 100));
        return (
          <div key={item.label} className="space-y-1.5">
            <div className="flex items-baseline justify-between gap-3 text-sm">
              <div className="min-w-0">
                <span className="font-medium text-[#0F172A] truncate block">
                  {item.label}
                </span>
                {item.secondaryLabel && (
                  <span className="text-xs text-[#64748B]">
                    {item.secondaryLabel}
                  </span>
                )}
              </div>
              <span className="shrink-0 font-semibold text-[#0F172A] tabular-nums">
                {valueFormatter(item.value)}
              </span>
            </div>
            <div className="h-2.5 w-full overflow-hidden rounded-full bg-[#F1F5F9]">
              <div
                className="h-full rounded-full transition-all duration-300"
                style={{ width: `${pct}%`, backgroundColor: accentColor }}
              />
            </div>
          </div>
        );
      })}
    </div>
  );
}
