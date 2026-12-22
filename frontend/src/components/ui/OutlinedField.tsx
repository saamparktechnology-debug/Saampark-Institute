'use client';

import React from 'react';

interface OutlinedFieldProps {
  label: string;
  icon?: React.ReactNode;
  rightElement?: React.ReactNode;
  accentColor?: 'violet' | 'emerald' | 'cyan' | 'amber';
  className?: string;
  children: React.ReactNode;
}

const ACCENT_CLASSES: Record<NonNullable<OutlinedFieldProps['accentColor']>, string> = {
  violet:
    'focus-within:border-violet-500 focus-within:ring-2 focus-within:ring-violet-500/20 [&>legend]:group-focus-within:text-violet-500',
  emerald:
    'focus-within:border-emerald-500 focus-within:ring-2 focus-within:ring-emerald-500/20 [&>legend]:group-focus-within:text-emerald-500',
  cyan:
    'focus-within:border-cyan-500 focus-within:ring-2 focus-within:ring-cyan-500/20 [&>legend]:group-focus-within:text-cyan-500',
  amber:
    'focus-within:border-amber-500 focus-within:ring-2 focus-within:ring-amber-500/20 [&>legend]:group-focus-within:text-amber-500',
};

/**
 * Outlined input container with a notched top border where the label sits
 * directly in the border break (Material Outlined Field style).
 */
export function OutlinedField({
  label,
  icon,
  rightElement,
  accentColor = 'violet',
  className = '',
  children,
}: OutlinedFieldProps) {
  return (
    <fieldset
      className={`group relative rounded-xl border border-slate-400/90 dark:border-slate-600/80 bg-white/95 dark:bg-slate-950/80 px-3 pb-2 pt-0.5 transition-all ${ACCENT_CLASSES[accentColor]} ${className}`}
    >
      <legend className="px-1.5 rounded bg-white/90 dark:bg-slate-950/90 text-[11px] font-bold uppercase tracking-wider text-slate-900 dark:text-slate-100 transition-colors">
        {label}
      </legend>
      <div className="flex items-center gap-2 min-w-0">
        {icon && <span className="text-slate-400 shrink-0 flex items-center">{icon}</span>}
        <div className="flex-1 min-w-0">{children}</div>
        {rightElement && <span className="shrink-0 flex items-center">{rightElement}</span>}
      </div>
    </fieldset>
  );
}
