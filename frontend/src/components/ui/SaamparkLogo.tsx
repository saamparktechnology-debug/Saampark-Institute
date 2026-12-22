'use client';

import React from 'react';

interface SaamparkLogoProps {
  className?: string;
}

/**
 * Animated, highlighted Saampark Institute emblem mark (preserves original colors).
 */
export function SaamparkLogo({ className = 'h-9 w-9' }: SaamparkLogoProps) {
  return (
    <span
      className={`relative inline-flex items-center justify-center shrink-0 select-none ${className}`}
    >
      {/* Subtle luminous highlight aura for visibility in both Light and Dark modes */}
      <span
        aria-hidden="true"
        className="absolute inset-0 rounded-xl bg-sky-400/20 dark:bg-sky-300/25 blur-md animate-logo-aura pointer-events-none"
      />
      <img
        src="/images/saampark-logo.png"
        alt="Saampark Institute"
        className="relative z-10 h-full w-full object-contain animate-logo-float drop-shadow-[0_2px_8px_rgba(0,119,230,0.45)] dark:drop-shadow-[0_0_10px_rgba(125,211,252,0.7)]"
      />
    </span>
  );
}
