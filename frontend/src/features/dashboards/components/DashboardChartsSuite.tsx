'use client';

import React from 'react';
import { useTheme } from '@/providers/AppProviders';
import {
  ChartLabelValue,
  HeatmapCellPoint,
  StackedSeriesPoint,
} from '../types/dashboards.types';

// ============================================================================
// REUSABLE CHART CARD WRAPPER (Explicit Dark/Light Mode Surface & Text)
// ============================================================================

function formatShortLabel(label: string, max = 12): string {
  const clean = (label || '').trim();
  if (clean.length <= max) return clean;
  return `${clean.slice(0, max - 1)}…`;
}

function buildSmoothCurvePath(pts: Array<{ x: number; y: number }>): string {
  if (pts.length === 0) return '';
  if (pts.length === 1) return `M ${pts[0].x},${pts[0].y}`;
  let d = `M ${pts[0].x},${pts[0].y}`;
  for (let i = 0; i < pts.length - 1; i++) {
    const p0 = pts[i];
    const p1 = pts[i + 1];
    const cx = (p0.x + p1.x) / 2;
    d += ` C ${cx},${p0.y} ${cx},${p1.y} ${p1.x},${p1.y}`;
  }
  return d;
}

function buildSmoothAreaPath(
  pts: Array<{ x: number; y: number }>,
  baselineY: number
): string {
  if (pts.length === 0) return '';
  const curve = buildSmoothCurvePath(pts);
  const last = pts[pts.length - 1];
  const first = pts[0];
  return `${curve} L ${last.x},${baselineY} L ${first.x},${baselineY} Z`;
}

export function ChartCardShell({
  title,
  subtitle,
  chartTypeBadge: _chartTypeBadge,
  children,
}: {
  title: string;
  subtitle: string;
  chartTypeBadge?: string;
  children: React.ReactNode;
}) {
  const { theme } = useTheme();
  const isDark = theme === 'dark';

  return (
    <div
      style={{
        backgroundColor: isDark ? '#111827' : '#FFFFFF',
        borderColor: isDark ? '#1E293B' : '#E2E8F0',
        color: isDark ? '#F8FAFC' : '#0F172A',
      }}
      className="rounded-2xl border p-5 card-3d flex flex-col justify-between gap-4 transition-colors duration-300"
    >
      <div className="flex items-start justify-between gap-2 min-w-0">
        <div className="min-w-0">
          <h3
            style={{ color: isDark ? '#F8FAFC' : '#0F172A' }}
            className="text-sm font-bold tracking-tight"
          >
            {title}
          </h3>
          {subtitle && (
            <p
              style={{ color: isDark ? '#94A3B8' : '#64748B' }}
              className="text-[11px] mt-0.5"
            >
              {subtitle}
            </p>
          )}
        </div>
      </div>
      <div className="w-full min-w-0">{children}</div>
    </div>
  );
}

// ============================================================================
// 1. LINE CHART (SVG Multi-Point Trajectory + Threshold Line)
// ============================================================================

export function SvgLineChart({
  data,
  lineColor = '#06B6D4',
  secondaryColor = '#F59E0B',
  unitSuffix = '',
}: {
  data: Array<{ label: string; primary: number; secondary?: number }>;
  lineColor?: string;
  secondaryColor?: string;
  unitSuffix?: string;
}) {
  const { theme } = useTheme();
  const isDark = theme === 'dark';

  const safeData =
    data.length >= 2
      ? data
      : [
          ...(data.length === 1 ? data : [{ label: 'Start', primary: 0, secondary: 50 }]),
          {
            label: 'Current',
            primary: data[0]?.primary ?? 85,
            secondary: data[0]?.secondary ?? 50,
          },
        ];

  const width = 460;
  const height = 180;
  const padX = 36;
  const padY = 24;
  const maxVal = Math.max(
    10,
    ...safeData.map((d) => Math.max(d.primary, d.secondary ?? 0))
  );

  const coords = safeData.map((d, idx) => {
    const x =
      padX + (idx / Math.max(1, safeData.length - 1)) * (width - padX * 2);
    const y =
      height - padY - (d.primary / maxVal) * (height - padY * 2);
    const y2 =
      d.secondary !== undefined
        ? height - padY - (d.secondary / maxVal) * (height - padY * 2)
        : null;
    return { ...d, x, y, y2 };
  });

  const primaryPts = coords.map((c) => ({ x: c.x, y: c.y }));
  const primaryPath = buildSmoothCurvePath(primaryPts);
  const primaryAreaPath = buildSmoothAreaPath(primaryPts, height - padY);
  const secondaryPts = coords
    .filter((c) => c.y2 !== null)
    .map((c) => ({ x: c.x, y: c.y2 as number }));
  const secondaryPath = buildSmoothCurvePath(secondaryPts);
  const lineGradId = `line3d_${lineColor.replace(/[^a-zA-Z0-9]/g, '')}`;

  return (
    <div className="space-y-2">
      <svg viewBox={`0 0 ${width} ${height}`} className="w-full h-44 overflow-hidden">
        <defs>
          <linearGradient id={lineGradId} x1="0" y1="0" x2="0" y2="1">
            <stop offset="0%" stopColor={lineColor} stopOpacity="0.34" />
            <stop offset="100%" stopColor={lineColor} stopOpacity="0.02" />
          </linearGradient>
        </defs>

        {[0.25, 0.5, 0.75, 1].map((ratio) => {
          const y = height - padY - ratio * (height - padY * 2);
          return (
            <g key={ratio}>
              <line
                x1={padX}
                y1={y}
                x2={width - padX}
                y2={y}
                stroke={isDark ? '#1E293B' : '#E2E8F0'}
                strokeDasharray="4 4"
              />
              <text
                x={4}
                y={y + 3}
                fill={isDark ? '#94A3B8' : '#64748B'}
                className="text-[9px] font-mono"
              >
                {Math.round(maxVal * ratio).toLocaleString('en-IN')}
                {unitSuffix}
              </text>
            </g>
          );
        })}

        <path d={primaryAreaPath} fill={`url(#${lineGradId})`} />

        {secondaryPath && (
          <path
            d={secondaryPath}
            fill="none"
            stroke={secondaryColor}
            strokeWidth="2"
            strokeDasharray="5 4"
          />
        )}

        {/* 3D Depth Shadow Ribbon */}
        <path
          d={primaryPath}
          transform="translate(0, 5)"
          fill="none"
          stroke={lineColor}
          strokeOpacity="0.22"
          strokeWidth="6"
          strokeLinecap="round"
        />

        <path
          d={primaryPath}
          fill="none"
          stroke={lineColor}
          strokeWidth="3.5"
          strokeLinecap="round"
          strokeLinejoin="round"
        />

        {coords.map((c, idx) => (
          <g key={`${c.label}-${idx}`}>
            <circle cx={c.x} cy={c.y} r="8" fill={lineColor} fillOpacity="0.18" />
            <circle
              cx={c.x}
              cy={c.y}
              r="4.5"
              fill={lineColor}
              stroke={isDark ? '#0F172A' : '#FFFFFF'}
              strokeWidth="2"
            />
            <circle cx={c.x - 1.2} cy={c.y - 1.2} r="1.2" fill="#FFFFFF" fillOpacity="0.85" />
            <text
              x={c.x}
              y={c.y - 10}
              textAnchor="middle"
              fill={isDark ? '#E2E8F0' : '#0F172A'}
              className="text-[9px] font-bold font-mono"
            >
              {c.primary.toLocaleString('en-IN')}
              {unitSuffix}
            </text>
            <text
              x={c.x}
              y={height - 6}
              textAnchor="middle"
              fill={isDark ? '#94A3B8' : '#64748B'}
              className="text-[9px]"
            >
              {formatShortLabel(c.label, 12)}
            </text>
          </g>
        ))}
      </svg>
    </div>
  );
}

// ============================================================================
// 2. AREA CHART (Gradient-Filled SVG Area Curve)
// ============================================================================

export function SvgAreaChart({
  data,
  strokeColor = '#8B5CF6',
  gradientId = 'argonAreaGrad',
  unitSuffix = '',
}: {
  data: Array<{ label: string; value: number }>;
  strokeColor?: string;
  gradientId?: string;
  unitSuffix?: string;
}) {
  const { theme } = useTheme();
  const isDark = theme === 'dark';

  const safeData =
    data.length >= 2
      ? data
      : [
          { label: 'Base', value: Math.max(5, Math.round((data[0]?.value ?? 40) * 0.6)) },
          ...(data.length === 1 ? data : [{ label: 'Now', value: 60 }]),
        ];

  const width = 460;
  const height = 180;
  const padX = 34;
  const padY = 24;
  const maxVal = Math.max(10, ...safeData.map((d) => d.value));

  const coords = safeData.map((d, idx) => {
    const x =
      padX + (idx / Math.max(1, safeData.length - 1)) * (width - padX * 2);
    const y =
      height - padY - (d.value / maxVal) * (height - padY * 2);
    return { ...d, x, y };
  });

  const pts = coords.map((c) => ({ x: c.x, y: c.y }));
  const linePath = buildSmoothCurvePath(pts);
  const areaPath = buildSmoothAreaPath(pts, height - padY);

  return (
    <svg viewBox={`0 0 ${width} ${height}`} className="w-full h-44 overflow-hidden">
      <defs>
        <linearGradient id={gradientId} x1="0" y1="0" x2="0" y2="1">
          <stop offset="0%" stopColor={strokeColor} stopOpacity="0.52" />
          <stop offset="65%" stopColor={strokeColor} stopOpacity="0.16" />
          <stop offset="100%" stopColor={strokeColor} stopOpacity="0.02" />
        </linearGradient>
      </defs>

      {[0.25, 0.5, 0.75, 1].map((ratio) => {
        const y = height - padY - ratio * (height - padY * 2);
        return (
          <g key={ratio}>
            <line
              x1={padX}
              y1={y}
              x2={width - padX}
              y2={y}
              stroke={isDark ? '#1E293B' : '#E2E8F0'}
              strokeDasharray="4 4"
            />
            <text
              x={4}
              y={y + 3}
              fill={isDark ? '#94A3B8' : '#64748B'}
              className="text-[9px] font-mono"
            >
              {Math.round(maxVal * ratio).toLocaleString('en-IN')}
              {unitSuffix}
            </text>
          </g>
        );
      })}

      <path d={areaPath} fill={`url(#${gradientId})`} />
      {/* 3D Depth Shadow Ribbon */}
      <path
        d={linePath}
        transform="translate(0, 5)"
        fill="none"
        stroke={strokeColor}
        strokeOpacity="0.22"
        strokeWidth="6"
        strokeLinecap="round"
      />
      <path
        d={linePath}
        fill="none"
        stroke={strokeColor}
        strokeWidth="3.5"
        strokeLinecap="round"
      />

      {coords.map((c, idx) => (
        <g key={`${c.label}-${idx}`}>
          <circle cx={c.x} cy={c.y} r="8" fill={strokeColor} fillOpacity="0.18" />
          <circle
            cx={c.x}
            cy={c.y}
            r="4.5"
            fill={strokeColor}
            stroke={isDark ? '#0F172A' : '#FFFFFF'}
            strokeWidth="2"
          />
          <circle cx={c.x - 1.2} cy={c.y - 1.2} r="1.2" fill="#FFFFFF" fillOpacity="0.85" />
          <text
            x={c.x}
            y={c.y - 10}
            textAnchor="middle"
            fill={isDark ? '#E2E8F0' : '#0F172A'}
            className="text-[9px] font-mono font-bold"
          >
            {c.value.toLocaleString('en-IN')}
            {unitSuffix}
          </text>
          <text
            x={c.x}
            y={height - 6}
            textAnchor="middle"
            fill={isDark ? '#94A3B8' : '#64748B'}
            className="text-[9px]"
          >
            {formatShortLabel(c.label, 12)}
          </text>
        </g>
      ))}
    </svg>
  );
}

// ============================================================================
// 3. STACKED AREA CHART (Cumulative Multi-Layer SVG Polygons)
// ============================================================================

export function SvgStackedAreaChart({
  data,
  seriesMeta,
}: {
  data: Array<{ label: string; s1: number; s2: number; s3: number }>;
  seriesMeta: [
    { label: string; color: string },
    { label: string; color: string },
    { label: string; color: string }
  ];
}) {
  const { theme } = useTheme();
  const isDark = theme === 'dark';

  const safeData =
    data.length >= 2
      ? data
      : [
          { label: 'P1', s1: 200, s2: 100, s3: 50 },
          ...(data.length === 1 ? data : [{ label: 'P2', s1: 500, s2: 200, s3: 100 }]),
        ];

  const width = 460;
  const height = 175;
  const padX = 30;
  const padY = 22;

  const totals = safeData.map((d) => d.s1 + d.s2 + d.s3);
  const maxTotal = Math.max(10, ...totals);

  const getX = (i: number) =>
    padX + (i / Math.max(1, safeData.length - 1)) * (width - padX * 2);
  const getY = (val: number) =>
    height - padY - (val / maxTotal) * (height - padY * 2);

  const baseline = height - padY;
  const topCoords = safeData.map((d, i) => ({ x: getX(i), y: getY(d.s1 + d.s2 + d.s3) }));
  const midCoords = safeData.map((d, i) => ({ x: getX(i), y: getY(d.s1 + d.s2) }));
  const lowCoords = safeData.map((d, i) => ({ x: getX(i), y: getY(d.s1) }));

  const topLine = buildSmoothCurvePath(topCoords);
  const topArea = buildSmoothAreaPath(topCoords, baseline);
  const midLine = buildSmoothCurvePath(midCoords);
  const midArea = buildSmoothAreaPath(midCoords, baseline);
  const lowLine = buildSmoothCurvePath(lowCoords);
  const lowArea = buildSmoothAreaPath(lowCoords, baseline);

  return (
    <div className="space-y-2">
      <svg viewBox={`0 0 ${width} ${height}`} className="w-full h-44 overflow-hidden">
        <defs>
          <linearGradient id="stackGrad3" x1="0" y1="0" x2="0" y2="1">
            <stop offset="0%" stopColor={seriesMeta[2].color} stopOpacity="0.48" />
            <stop offset="100%" stopColor={seriesMeta[2].color} stopOpacity="0.06" />
          </linearGradient>
          <linearGradient id="stackGrad2" x1="0" y1="0" x2="0" y2="1">
            <stop offset="0%" stopColor={seriesMeta[1].color} stopOpacity="0.54" />
            <stop offset="100%" stopColor={seriesMeta[1].color} stopOpacity="0.08" />
          </linearGradient>
          <linearGradient id="stackGrad1" x1="0" y1="0" x2="0" y2="1">
            <stop offset="0%" stopColor={seriesMeta[0].color} stopOpacity="0.65" />
            <stop offset="100%" stopColor={seriesMeta[0].color} stopOpacity="0.12" />
          </linearGradient>
        </defs>

        {[0.25, 0.5, 0.75, 1].map((ratio) => {
          const y = height - padY - ratio * (height - padY * 2);
          return (
            <g key={ratio}>
              <line
                x1={padX}
                y1={y}
                x2={width - padX}
                y2={y}
                stroke={isDark ? '#1E293B' : '#E2E8F0'}
                strokeDasharray="4 4"
              />
              <text
                x={2}
                y={y + 3}
                fill={isDark ? '#94A3B8' : '#64748B'}
                className="text-[8px] font-mono"
              >
                {Math.round(maxTotal * ratio).toLocaleString('en-IN')}
              </text>
            </g>
          );
        })}

        <path d={topArea} fill="url(#stackGrad3)" />
        <path d={topLine} transform="translate(0, 4)" fill="none" stroke={seriesMeta[2].color} strokeOpacity="0.2" strokeWidth="4" />
        <path d={topLine} fill="none" stroke={seriesMeta[2].color} strokeWidth="2.5" strokeLinecap="round" />

        <path d={midArea} fill="url(#stackGrad2)" />
        <path d={midLine} fill="none" stroke={seriesMeta[1].color} strokeWidth="2.5" strokeLinecap="round" />

        <path d={lowArea} fill="url(#stackGrad1)" />
        <path d={lowLine} transform="translate(0, 4)" fill="none" stroke={seriesMeta[0].color} strokeOpacity="0.22" strokeWidth="5" />
        <path d={lowLine} fill="none" stroke={seriesMeta[0].color} strokeWidth="3" strokeLinecap="round" />

        {safeData.map((d, i) => (
          <g key={`${d.label}-${i}`}>
            <circle cx={getX(i)} cy={getY(d.s1)} r="7" fill={seriesMeta[0].color} fillOpacity="0.18" />
            <circle
              cx={getX(i)}
              cy={getY(d.s1)}
              r="4"
              fill={seriesMeta[0].color}
              stroke={isDark ? '#0F172A' : '#FFFFFF'}
              strokeWidth="1.8"
            >
              <title>{`${d.label} • ${seriesMeta[0].label}: ${d.s1.toLocaleString('en-IN')}`}</title>
            </circle>
            <text
              x={getX(i)}
              y={height - 5}
              textAnchor="middle"
              fill={isDark ? '#94A3B8' : '#64748B'}
              className="text-[9px]"
            >
              {formatShortLabel(d.label, 12)}
            </text>
          </g>
        ))}
      </svg>

      <div className="flex flex-wrap items-center justify-center gap-4 text-[11px]">
        {seriesMeta.map((s) => (
          <span key={s.label} className="flex items-center gap-1.5">
            <span
              style={{ backgroundColor: s.color }}
              className="w-2.5 h-2.5 rounded-full inline-block"
            />
            <span style={{ color: isDark ? '#CBD5E1' : '#334155' }}>{s.label}</span>
          </span>
        ))}
      </div>
    </div>
  );
}

// ============================================================================
// 4. COLUMN CHART (Centered Flex Columns with Value Callouts)
// ============================================================================

export function SvgColumnChart({
  data,
  unitSuffix = '',
}: {
  data: ChartLabelValue[];
  unitSuffix?: string;
}) {
  const { theme } = useTheme();
  const isDark = theme === 'dark';
  const safeData =
    data.length > 0 ? data : [{ label: 'Current', value: 0, color: '#06B6D4' }];
  const maxVal = Math.max(1, ...safeData.map((d) => d.value));

  return (
    <div
      style={{ borderColor: isDark ? '#1E293B' : '#E2E8F0' }}
      className="flex items-end justify-around gap-3 h-44 pt-6 px-3 border-b"
    >
      {safeData.map((item, idx) => {
        const heightPct =
          item.value > 0 ? Math.max(14, Math.round((item.value / maxVal) * 100)) : 8;
        return (
          <div
            key={`${item.label}-${idx}`}
            className="flex-1 flex flex-col items-center justify-end h-full gap-1.5 max-w-[72px]"
          >
            <span
              style={{ color: isDark ? '#E2E8F0' : '#0F172A' }}
              className="text-[10px] font-mono font-bold whitespace-nowrap"
            >
              {item.value.toLocaleString('en-IN')}
              {unitSuffix}
            </span>
            <div
              style={{
                height: `${heightPct}%`,
                background: `linear-gradient(180deg, ${item.color || '#06B6D4'} 0%, ${item.color || '#06B6D4'}CC 100%)`,
              }}
              className="w-full max-w-[44px] rounded-t-xl shadow-md transition-all duration-300 hover:-translate-y-0.5 hover:brightness-110"
            />
            <span
              style={{ color: isDark ? '#94A3B8' : '#64748B' }}
              className="text-[10px] truncate max-w-full pb-1.5"
            >
              {item.label}
            </span>
          </div>
        );
      })}
    </div>
  );
}

// ============================================================================
// 5. HORIZONTAL BAR CHART
// ============================================================================

export function SvgHorizontalBarChart({
  data,
  unitSuffix = '',
}: {
  data: ChartLabelValue[];
  unitSuffix?: string;
}) {
  const { theme } = useTheme();
  const isDark = theme === 'dark';
  const safeData =
    data.length > 0 ? data : [{ label: 'Active', value: 0, color: '#8B5CF6' }];
  const maxVal = Math.max(1, ...safeData.map((d) => d.value));

  return (
    <div className="space-y-3">
      {safeData.map((item, idx) => {
        const widthPct =
          item.value > 0 ? Math.max(8, Math.round((item.value / maxVal) * 100)) : 4;
        return (
          <div key={`${item.label}-${idx}`} className="space-y-1 text-xs">
            <div className="flex items-center justify-between">
              <span
                style={{ color: isDark ? '#E2E8F0' : '#0F172A' }}
                className="font-semibold truncate pr-2"
              >
                {item.label}
              </span>
              <span className="font-mono font-bold text-cyan-600 dark:text-cyan-400">
                {item.value}
                {unitSuffix}
              </span>
            </div>
            <div
              style={{ backgroundColor: isDark ? '#1E293B' : '#E2E8F0' }}
              className="w-full h-2.5 rounded-full overflow-hidden"
            >
              <div
                style={{
                  width: `${widthPct}%`,
                  backgroundColor: item.color || '#8B5CF6',
                }}
                className="h-full rounded-full transition-all duration-300"
              />
            </div>
          </div>
        );
      })}
    </div>
  );
}

// ============================================================================
// 6. STACKED BAR CHART (Multi-Segment Horizontal Stacked Bars)
// ============================================================================

export function SvgStackedBarChart({
  rows,
  unitPrefix = '',
}: {
  rows: StackedSeriesPoint[];
  unitPrefix?: string;
}) {
  const { theme } = useTheme();
  const isDark = theme === 'dark';
  const legendItems = rows[0]?.segments || [];

  return (
    <div className="space-y-3.5">
      {rows.map((row) => {
        const rawSum = row.segments.reduce((acc, s) => acc + s.value, 0);
        const rowTotal = Math.max(1, rawSum);
        return (
          <div key={row.label} className="space-y-1.5 text-xs">
            <div className="flex items-center justify-between gap-2">
              <span
                style={{ color: isDark ? '#F8FAFC' : '#0F172A' }}
                className="font-bold font-mono"
              >
                {row.label}
              </span>
              <span
                style={{ color: isDark ? '#94A3B8' : '#64748B' }}
                className="text-[11px] font-mono truncate"
              >
                {row.segments
                  .map((s) => `${s.label}: ${unitPrefix}${s.value}`)
                  .join(' • ')}
              </span>
            </div>
            <div
              style={{ backgroundColor: isDark ? '#1E293B' : '#E2E8F0' }}
              className="w-full h-3.5 rounded-full overflow-hidden flex"
            >
              {rawSum === 0 ? (
                <div
                  style={{ backgroundColor: isDark ? '#334155' : '#CBD5E1' }}
                  className="w-full h-full opacity-50"
                />
              ) : (
                row.segments.map((seg) => {
                  const pct = (seg.value / rowTotal) * 100;
                  if (pct <= 0) return null;
                  return (
                    <div
                      key={seg.key}
                      style={{
                        width: `${pct}%`,
                        backgroundColor: seg.color,
                      }}
                      title={`${seg.label}: ${unitPrefix}${seg.value}`}
                      className="h-full transition-all duration-300"
                    />
                  );
                })
              )}
            </div>
          </div>
        );
      })}

      {legendItems.length > 0 && (
        <div className="flex flex-wrap items-center gap-4 pt-1 text-[11px]">
          {legendItems.map((seg) => (
            <span key={seg.key} className="flex items-center gap-1.5">
              <span
                style={{ backgroundColor: seg.color }}
                className="w-2.5 h-2.5 rounded-sm inline-block"
              />
              <span style={{ color: isDark ? '#CBD5E1' : '#334155' }}>{seg.label}</span>
            </span>
          ))}
        </div>
      )}
    </div>
  );
}

// ============================================================================
// 7. PIE CHART (Full-Sector SVG Trigonometric Arc Pie with Zero-State Ring)
// ============================================================================

function polarToCartesian(cx: number, cy: number, r: number, angleInDegrees: number) {
  const rad = ((angleInDegrees - 90) * Math.PI) / 180.0;
  return {
    x: cx + r * Math.cos(rad),
    y: cy + r * Math.sin(rad),
  };
}

function describePieSlice(
  cx: number,
  cy: number,
  r: number,
  startAngle: number,
  endAngle: number
) {
  const clampedEnd = endAngle - startAngle >= 360 ? startAngle + 359.99 : endAngle;
  const start = polarToCartesian(cx, cy, r, clampedEnd);
  const end = polarToCartesian(cx, cy, r, startAngle);
  const largeArcFlag = clampedEnd - startAngle <= 180 ? '0' : '1';
  return [
    'M',
    cx,
    cy,
    'L',
    start.x,
    start.y,
    'A',
    r,
    r,
    0,
    largeArcFlag,
    0,
    end.x,
    end.y,
    'Z',
  ].join(' ');
}

export function SvgPieChart({ data }: { data: ChartLabelValue[] }) {
  const { theme } = useTheme();
  const isDark = theme === 'dark';

  const rawTotal = data.reduce((acc, d) => acc + d.value, 0);
  const total = Math.max(1, rawTotal);
  let cumulativeAngle = 0;

  return (
    <div className="flex flex-col sm:flex-row items-center justify-between gap-4">
      <svg viewBox="0 0 160 160" className="w-36 h-36 shrink-0 drop-shadow-md">
        {rawTotal <= 0 ? (
          <>
            <circle
              cx="80"
              cy="80"
              r="68"
              fill={isDark ? '#1E293B' : '#F1F5F9'}
              stroke={isDark ? '#334155' : '#CBD5E1'}
              strokeWidth="2"
            />
            <text
              x="80"
              y="83"
              textAnchor="middle"
              fill={isDark ? '#94A3B8' : '#64748B'}
              className="text-[10px] font-bold"
            >
              No Records Yet
            </text>
          </>
        ) : (
          data.map((slice, idx) => {
            const val = slice.value > 0 ? slice.value : 0;
            const angle = (val / total) * 360;
            if (angle <= 0) return null;
            const path = describePieSlice(
              80,
              80,
              70,
              cumulativeAngle,
              cumulativeAngle + angle
            );
            cumulativeAngle += angle;
            return (
              <path
                key={`${slice.label}-${idx}`}
                d={path}
                fill={slice.color || '#06B6D4'}
                stroke={isDark ? '#111827' : '#FFFFFF'}
                strokeWidth="2"
              />
            );
          })
        )}
      </svg>

      <div className="flex-1 min-w-0 space-y-2 w-full text-xs">
        {data.map((slice) => {
          const pct = rawTotal > 0 ? Math.round((slice.value / total) * 100) : 0;
          return (
            <div key={slice.label} className="flex items-center justify-between gap-3">
              <span className="flex items-center gap-2 min-w-0">
                <span
                  style={{ backgroundColor: slice.color || '#06B6D4' }}
                  className="w-2.5 h-2.5 rounded-full inline-block shrink-0"
                />
                <span
                  style={{ color: isDark ? '#CBD5E1' : '#334155' }}
                  className="truncate"
                >
                  {slice.label}
                </span>
              </span>
              <span
                style={{ color: isDark ? '#F8FAFC' : '#0F172A' }}
                className="font-mono font-bold whitespace-nowrap shrink-0"
              >
                {slice.value} ({pct}%)
              </span>
            </div>
          );
        })}
      </div>
    </div>
  );
}

// ============================================================================
// 8. DONUT CHART (Multi-Segment Ring Chart with Center Callout)
// ============================================================================

export function SvgDonutChart({
  data,
  centerTitle,
  centerValue,
}: {
  data: ChartLabelValue[];
  centerTitle: string;
  centerValue: string;
}) {
  const { theme } = useTheme();
  const isDark = theme === 'dark';

  const rawTotal = data.reduce((acc, d) => acc + d.value, 0);
  const total = Math.max(1, rawTotal);
  const radius = 56;
  const circumference = 2 * Math.PI * radius;
  let accumulatedFraction = 0;

  return (
    <div className="flex flex-col sm:flex-row items-center justify-between gap-4">
      <div className="relative w-36 h-36 shrink-0 flex items-center justify-center">
        <svg viewBox="0 0 140 140" className="w-36 h-36 -rotate-90 drop-shadow-md">
          <circle
            cx="70"
            cy="70"
            r={radius}
            fill="transparent"
            stroke={isDark ? '#1E293B' : '#E2E8F0'}
            strokeWidth="16"
          />
          {data.map((seg, idx) => {
            const frac = seg.value / total;
            if (frac <= 0) return null;
            const dash = frac * circumference;
            const offset = -accumulatedFraction * circumference;
            accumulatedFraction += frac;
            return (
              <circle
                key={`${seg.label}-${idx}`}
                cx="70"
                cy="70"
                r={radius}
                fill="transparent"
                stroke={seg.color || '#10B981'}
                strokeWidth="16"
                strokeDasharray={`${dash} ${circumference}`}
                strokeDashoffset={offset}
              />
            );
          })}
        </svg>
        <div className="absolute inset-0 flex flex-col items-center justify-center text-center px-2">
          <span
            style={{ color: isDark ? '#94A3B8' : '#64748B' }}
            className="text-[10px] uppercase tracking-wider"
          >
            {centerTitle}
          </span>
          <span
            style={{ color: isDark ? '#F8FAFC' : '#0F172A' }}
            className="text-xs font-extrabold font-mono mt-0.5"
          >
            {centerValue}
          </span>
        </div>
      </div>

      <div className="flex-1 min-w-0 space-y-2 w-full text-xs">
        {data.map((seg) => (
          <div key={seg.label} className="flex items-center justify-between gap-3">
            <span className="flex items-center gap-2 min-w-0">
              <span
                style={{ backgroundColor: seg.color || '#10B981' }}
                className="w-2.5 h-2.5 rounded-full inline-block shrink-0"
              />
              <span
                style={{ color: isDark ? '#CBD5E1' : '#334155' }}
                className="truncate"
              >
                {seg.label}
              </span>
            </span>
            <span
              style={{ color: isDark ? '#F8FAFC' : '#0F172A' }}
              className="font-mono font-bold whitespace-nowrap shrink-0"
            >
              {seg.value.toLocaleString('en-IN')}
            </span>
          </div>
        ))}
      </div>
    </div>
  );
}

// ============================================================================
// 9. HEATMAP GRID (2D Row × Column Intensity Matrix)
// ============================================================================

export function SvgHeatmapGrid({
  cells,
  accentRgb = '16, 185, 129',
}: {
  cells: HeatmapCellPoint[];
  accentRgb?: string;
}) {
  const { theme } = useTheme();
  const isDark = theme === 'dark';

  const rowLabels = Array.from(new Set(cells.map((c) => c.rowLabel)));
  const colLabels = Array.from(new Set(cells.map((c) => c.colLabel)));
  const maxVal = Math.max(1, ...cells.map((c) => c.value));

  return (
    <div className="overflow-x-auto">
      <table className="w-full text-center text-[11px] border-separate border-spacing-1.5">
        <thead>
          <tr>
            <th
              style={{ color: isDark ? '#94A3B8' : '#64748B' }}
              className="text-left font-semibold px-1"
            >
              Matrix
            </th>
            {colLabels.map((col) => (
              <th
                key={col}
                style={{ color: isDark ? '#94A3B8' : '#64748B' }}
                className="font-mono px-1.5 py-1"
              >
                {col}
              </th>
            ))}
          </tr>
        </thead>
        <tbody>
          {rowLabels.map((row) => (
            <tr key={row}>
              <td
                style={{ color: isDark ? '#CBD5E1' : '#334155' }}
                className="text-left font-mono font-bold pr-2"
              >
                {row}
              </td>
              {colLabels.map((col) => {
                const match = cells.find(
                  (c) => c.rowLabel === row && c.colLabel === col
                );
                const val = match?.value ?? 0;
                const alpha = val === 0 ? 0.12 : 0.25 + (val / maxVal) * 0.7;
                return (
                  <td
                    key={`${row}-${col}`}
                    style={{
                      backgroundColor: `rgba(${accentRgb}, ${alpha.toFixed(2)})`,
                      color: isDark ? '#F8FAFC' : '#0F172A',
                    }}
                    className="rounded-lg py-2 px-2 font-mono font-bold"
                    title={`${row} × ${col}: ${val}`}
                  >
                    {val}
                  </td>
                );
              })}
            </tr>
          ))}
        </tbody>
      </table>
    </div>
  );
}

// ============================================================================
// 10. SUNBURST DIAGRAM (2-Ring Concentric Hierarchical SVG Annular Sectors)
// ============================================================================

function describeAnnularSector(
  cx: number,
  cy: number,
  innerR: number,
  outerR: number,
  startAngle: number,
  endAngle: number
) {
  const clampedEnd = endAngle - startAngle >= 360 ? startAngle + 359.99 : endAngle;
  const p1 = polarToCartesian(cx, cy, outerR, clampedEnd);
  const p2 = polarToCartesian(cx, cy, outerR, startAngle);
  const p3 = polarToCartesian(cx, cy, innerR, startAngle);
  const p4 = polarToCartesian(cx, cy, innerR, clampedEnd);
  const largeArc = clampedEnd - startAngle <= 180 ? '0' : '1';

  return [
    'M',
    p1.x,
    p1.y,
    'A',
    outerR,
    outerR,
    0,
    largeArc,
    0,
    p2.x,
    p2.y,
    'L',
    p3.x,
    p3.y,
    'A',
    innerR,
    innerR,
    0,
    largeArc,
    1,
    p4.x,
    p4.y,
    'Z',
  ].join(' ');
}

export function SvgSunburstChart({
  nodes,
}: {
  nodes: Array<{
    label: string;
    value: number;
    color: string;
    children?: Array<{ label: string; value: number; color: string }>;
  }>;
}) {
  const { theme } = useTheme();
  const isDark = theme === 'dark';

  const total = Math.max(
    1,
    nodes.reduce((acc, n) => acc + Math.max(1, n.value), 0)
  );
  let innerCursor = 0;

  return (
    <div className="flex flex-col sm:flex-row items-center justify-between gap-4">
      <svg viewBox="0 0 180 180" className="w-40 h-40 shrink-0">
        {nodes.map((node, idx) => {
          const val = Math.max(1, node.value);
          const span = (val / total) * 360;
          const start = innerCursor;
          const end = innerCursor + span;
          innerCursor = end;

          const innerPath = describeAnnularSector(90, 90, 24, 52, start, end);
          const children = node.children || [];
          const childTotal = Math.max(
            1,
            children.reduce((a, b) => a + Math.max(1, b.value), 0)
          );
          let childCursor = start;

          return (
            <g key={`${node.label}-${idx}`}>
              <path
                d={innerPath}
                fill={node.color}
                stroke={isDark ? '#111827' : '#FFFFFF'}
                strokeWidth="1.5"
              >
                <title>{`${node.label}: ${node.value}`}</title>
              </path>
              {children.map((ch, cIdx) => {
                const cSpan = (Math.max(1, ch.value) / childTotal) * span;
                const cStart = childCursor;
                const cEnd = childCursor + cSpan;
                childCursor = cEnd;
                const outerPath = describeAnnularSector(90, 90, 55, 82, cStart, cEnd);
                return (
                  <path
                    key={`${ch.label}-${cIdx}`}
                    d={outerPath}
                    fill={ch.color || node.color}
                    fillOpacity={0.78}
                    stroke={isDark ? '#111827' : '#FFFFFF'}
                    strokeWidth="1.5"
                  >
                    <title>{`${node.label} → ${ch.label}: ${ch.value}`}</title>
                  </path>
                );
              })}
            </g>
          );
        })}
        <circle
          cx="90"
          cy="90"
          r="21"
          fill={isDark ? '#111827' : '#FFFFFF'}
        />
        <text
          x="90"
          y="87"
          textAnchor="middle"
          fill={isDark ? '#94A3B8' : '#64748B'}
          className="text-[7px] font-bold uppercase tracking-wider"
        >
          TOTAL
        </text>
        <text
          x="90"
          y="97"
          textAnchor="middle"
          fill={isDark ? '#F8FAFC' : '#0F172A'}
          className="text-[8px] font-mono font-extrabold"
        >
          {total >= 1000 ? `${Math.round(total / 1000)}K` : total}
        </text>
      </svg>

      <div className="flex-1 min-w-0 space-y-2 w-full text-xs">
        {nodes.map((n) => (
          <div key={n.label} className="space-y-1">
            <div
              style={{ color: isDark ? '#F8FAFC' : '#0F172A' }}
              className="flex items-center justify-between gap-3 font-bold"
            >
              <span className="flex items-center gap-2 min-w-0">
                <span
                  style={{ backgroundColor: n.color }}
                  className="w-2.5 h-2.5 rounded-full inline-block shrink-0"
                />
                <span className="truncate">{n.label}</span>
              </span>
              <span className="font-mono whitespace-nowrap shrink-0">{n.value.toLocaleString('en-IN')}</span>
            </div>
            {n.children && (
              <div
                style={{ color: isDark ? '#94A3B8' : '#64748B' }}
                className="pl-4 flex flex-wrap gap-2 text-[11px]"
              >
                {n.children.map((ch) => (
                  <span key={ch.label}>
                    • {ch.label}: <strong className="font-mono">{ch.value.toLocaleString('en-IN')}</strong>
                  </span>
                ))}
              </div>
            )}
          </div>
        ))}
      </div>
    </div>
  );
}

// ============================================================================
// 11. RADAR / SPIDER CHART (5-Axis Polygon Telemetry)
// ============================================================================

export function SvgRadarChart({
  axes,
  strokeColor = '#06B6D4',
}: {
  axes: ChartLabelValue[];
  strokeColor?: string;
}) {
  const { theme } = useTheme();
  const isDark = theme === 'dark';

  const safeAxes =
    axes.length >= 3
      ? axes
      : [
          { label: 'Attendance', value: 90 },
          { label: 'Progress', value: 85 },
          { label: 'Assessments', value: 92 },
          { label: 'Fees', value: 100 },
          { label: 'Engagement', value: 88 },
        ];

  const cx = 100;
  const cy = 95;
  const maxR = 62;
  const count = safeAxes.length;

  const getPoint = (idx: number, radiusRatio: number) => {
    const angle = (Math.PI * 2 * idx) / count - Math.PI / 2;
    return {
      x: cx + maxR * radiusRatio * Math.cos(angle),
      y: cy + maxR * radiusRatio * Math.sin(angle),
    };
  };

  const dataPolygon = safeAxes
    .map((ax, idx) => {
      const ratio = Math.min(1, Math.max(0.1, ax.value / 100));
      const pt = getPoint(idx, ratio);
      return `${pt.x},${pt.y}`;
    })
    .join(' ');

  return (
    <div className="flex items-center justify-center">
      <svg viewBox="0 0 200 190" className="w-52 h-48 overflow-hidden">
        {[0.33, 0.66, 1].map((ring) => {
          const ringPts = safeAxes
            .map((_a, idx) => {
              const p = getPoint(idx, ring);
              return `${p.x},${p.y}`;
            })
            .join(' ');
          return (
            <polygon
              key={ring}
              points={ringPts}
              fill="none"
              stroke={isDark ? '#1E293B' : '#E2E8F0'}
              strokeWidth="1"
            />
          );
        })}

        {safeAxes.map((ax, idx) => {
          const end = getPoint(idx, 1);
          const labelPt = getPoint(idx, 1.24);
          return (
            <g key={ax.label}>
              <line
                x1={cx}
                y1={cy}
                x2={end.x}
                y2={end.y}
                stroke={isDark ? '#1E293B' : '#E2E8F0'}
              />
              <text
                x={labelPt.x}
                y={labelPt.y}
                textAnchor="middle"
                fill={isDark ? '#CBD5E1' : '#334155'}
                className="text-[8px] font-semibold"
              >
                {ax.label} ({ax.value}%)
              </text>
            </g>
          );
        })}

        <polygon
          points={dataPolygon}
          fill={strokeColor}
          fillOpacity="0.28"
          stroke={strokeColor}
          strokeWidth="2.5"
        />
      </svg>
    </div>
  );
}
