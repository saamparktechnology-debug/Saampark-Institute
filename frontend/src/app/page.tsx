'use client';

import Link from 'next/link';
import {
  Sun,
  Moon,
  ShieldCheck,
  ArrowRight,
  GraduationCap,
  BookOpen,
  Headphones,
  Award,
} from 'lucide-react';
import { ROLE_PORTAL_CONFIG } from '@/features/auth';
import { RolePanelType } from '@/features/auth/types/auth.types';
import { useTheme } from '@/providers/AppProviders';

const ROLE_ICONS: Record<RolePanelType, React.ReactNode> = {
  ADMIN: <ShieldCheck className="w-4 h-4" />,
  STUDENT: <GraduationCap className="w-4 h-4" />,
  TEACHER: <BookOpen className="w-4 h-4" />,
  SUPPORT: <Headphones className="w-4 h-4" />,
};

export default function HomePage() {
  const roles: RolePanelType[] = ['STUDENT', 'TEACHER', 'ADMIN', 'SUPPORT'];
  const { theme, toggleTheme } = useTheme();
  const isDark = theme === 'dark';

  return (
    <main
      style={{
        backgroundColor: isDark ? '#090D16' : '#E2E8F0',
        color: isDark ? '#F8FAFC' : '#0F172A',
      }}
      className="relative min-h-screen flex flex-col justify-between p-4 sm:p-6 transition-colors duration-300 overflow-hidden"
    >
      {/* Animated Background Image Layer */}
      <div
        aria-hidden="true"
        style={{
          backgroundImage: "url('/images/login-bg.jpg')",
          backgroundSize: 'cover',
          backgroundPosition: 'center',
          filter: isDark ? 'none' : 'brightness(1.55) contrast(0.92) saturate(1.45)',
        }}
        className="pointer-events-none fixed inset-0 animate-bg-drift"
      />
      {/* Animated Liquid Aurora Orbs */}
      <div
        aria-hidden="true"
        className={`pointer-events-none fixed -top-24 -left-24 w-96 h-96 rounded-full blur-3xl animate-aurora-float ${
          isDark ? 'bg-violet-500/25' : 'bg-violet-400/45'
        }`}
      />
      <div
        aria-hidden="true"
        style={{ animationDelay: '-3s' }}
        className={`pointer-events-none fixed -bottom-24 -right-24 w-96 h-96 rounded-full blur-3xl animate-aurora-float ${
          isDark ? 'bg-cyan-400/25' : 'bg-cyan-300/50'
        }`}
      />
      {/* Contrast-balancing Scrim */}
      <div
        aria-hidden="true"
        className={`pointer-events-none fixed inset-0 transition-colors duration-300 ${
          isDark
            ? 'bg-gradient-to-br from-[#060913]/62 via-[#0B1120]/38 to-[#060913]/68'
            : 'bg-gradient-to-br from-white/35 via-sky-50/25 to-violet-100/30'
        }`}
      />

      <header className="relative z-10 max-w-5xl w-full mx-auto flex items-center justify-between gap-3">
        <div className="flex items-center gap-2.5 px-3 py-1.5 rounded-2xl liquid-glass">
          <img
            src="/images/saampark-logo.png"
            alt="Saampark Institute"
            className="h-9 w-9 object-contain shrink-0 dark:drop-shadow-[0_0_8px_rgba(255,255,255,0.65)]"
          />
          <div>
            <span className="font-bold tracking-tight text-sm text-slate-900 dark:text-white block leading-tight">
              Saampark Institute
            </span>
            <span className="text-[10px] font-medium text-slate-800 dark:text-slate-200">
              Learning Portal
            </span>
          </div>
        </div>

        <button
          type="button"
          onClick={toggleTheme}
          aria-label="Toggle Dark or Light Mode"
          className="flex items-center gap-1.5 px-3 py-1.5 rounded-xl text-xs font-semibold text-slate-900 dark:text-white liquid-glass liquid-glass-interactive cursor-pointer"
        >
          {isDark ? (
            <>
              <Sun className="w-3.5 h-3.5 text-amber-400" />
              <span>Light</span>
            </>
          ) : (
            <>
              <Moon className="w-3.5 h-3.5 text-indigo-700" />
              <span>Dark</span>
            </>
          )}
        </button>
      </header>

      <div className="relative z-10 max-w-5xl w-full mx-auto my-auto py-6 space-y-5">
        <div className="text-center space-y-1.5 max-w-lg mx-auto px-5 py-3.5 rounded-2xl liquid-glass">
          <h1 className="text-xl sm:text-3xl font-extrabold tracking-tight text-slate-900 dark:text-white">
            Saampark Institute
          </h1>
          <p className="text-xs font-medium text-slate-800 dark:text-slate-200">
            Select your portal to sign in or verify a certificate.
          </p>
        </div>

        <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-4 gap-3.5 text-left">
          {roles.map((role) => {
            const cfg = ROLE_PORTAL_CONFIG[role];
            return (
              <Link
                key={role}
                href={cfg.loginPath}
                className="group rounded-2xl p-4 liquid-glass liquid-glass-interactive flex flex-col justify-between gap-4"
              >
                <div className="space-y-2.5">
                  <div className="flex items-center justify-between gap-2">
                    <div
                      className={`h-9 w-9 rounded-xl bg-gradient-to-br ${cfg.accentGradient} flex items-center justify-center text-white shadow-md shrink-0`}
                    >
                      {ROLE_ICONS[role]}
                    </div>
                    <span className="text-[10px] font-bold uppercase tracking-widest px-2 py-0.5 rounded-full bg-white/60 dark:bg-white/10 text-slate-800 dark:text-slate-200">
                      {cfg.badgeLabel}
                    </span>
                  </div>
                  <div>
                    <h2 className="text-sm font-extrabold text-slate-900 dark:text-white leading-snug">
                      {cfg.portalTitle}
                    </h2>
                    <p className="text-[11px] font-medium text-slate-800 dark:text-slate-200 mt-1 leading-relaxed">
                      {cfg.portalSubtitle}
                    </p>
                  </div>
                </div>

                <div className="flex items-center justify-between pt-1 border-t border-slate-900/10 dark:border-white/15">
                  <span
                    className={`px-3 py-1.5 rounded-lg text-[11px] font-bold text-white bg-gradient-to-r ${cfg.accentGradient} btn-3d inline-flex items-center gap-1`}
                  >
                    Sign In <ArrowRight className="w-3 h-3 group-hover:translate-x-0.5 transition-transform" />
                  </span>
                  <span className="text-[11px] font-semibold text-slate-700 dark:text-slate-300">
                    Open →
                  </span>
                </div>
              </Link>
            );
          })}
        </div>

        <div className="flex justify-center pt-1">
          <Link
            href="/verify-certificate?code=CERT-ARGON-2026-PHYS401-0042"
            className="inline-flex items-center gap-2 px-4 py-2 rounded-xl text-xs font-bold text-slate-900 dark:text-cyan-300 liquid-glass liquid-glass-interactive"
          >
            <Award className="w-4 h-4 text-cyan-700 dark:text-cyan-400" />
            Verify a Certificate
            <ArrowRight className="w-3.5 h-3.5" />
          </Link>
        </div>
      </div>

      <footer className="relative z-10 max-w-5xl w-full mx-auto flex justify-center pt-2">
        <span className="px-3.5 py-1 rounded-full text-[11px] font-medium text-slate-900 dark:text-slate-200 liquid-glass">
          Saampark Institute Private Limited
        </span>
      </footer>
    </main>
  );
}
