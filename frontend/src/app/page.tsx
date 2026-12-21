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

const PORTAL_META: Record<
  RolePanelType,
  { title: string; shortDesc: string; icon: React.ReactNode }
> = {
  STUDENT: {
    title: 'Student Portal',
    shortDesc: 'Courses, live classes & wallet',
    icon: <GraduationCap className="w-5 h-5" />,
  },
  TEACHER: {
    title: 'Faculty Portal',
    shortDesc: 'Classes, grading & payouts',
    icon: <BookOpen className="w-5 h-5" />,
  },
  ADMIN: {
    title: 'Admin Portal',
    shortDesc: 'Users, billing & settings',
    icon: <ShieldCheck className="w-5 h-5" />,
  },
  SUPPORT: {
    title: 'Support Desk',
    shortDesc: 'Tickets & student help',
    icon: <Headphones className="w-5 h-5" />,
  },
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
      className="relative min-h-screen flex flex-col justify-between p-4 sm:p-8 transition-colors duration-300 overflow-hidden"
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
            : 'bg-gradient-to-br from-white/30 via-sky-50/20 to-violet-100/25'
        }`}
      />

      <header className="relative z-10 max-w-5xl w-full mx-auto flex items-center justify-between gap-3">
        <div className="flex items-center gap-2.5 px-3 py-1.5 rounded-2xl liquid-glass">
          <img
            src="/images/saampark-logo.png"
            alt="Saampark Institute"
            className="h-8 w-8 object-contain shrink-0 dark:drop-shadow-[0_0_8px_rgba(255,255,255,0.65)]"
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
          className="flex items-center gap-1.5 px-3 py-2 rounded-xl text-xs font-semibold text-slate-900 dark:text-white liquid-glass liquid-glass-interactive cursor-pointer"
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

      <div className="relative z-10 max-w-4xl w-full mx-auto my-auto py-6 space-y-5">
        <div className="text-center space-y-1">
          <h1 className="text-2xl sm:text-4xl font-extrabold tracking-tight text-slate-900 dark:text-white drop-shadow-sm">
            Choose Your Portal
          </h1>
          <p className="text-xs sm:text-sm font-medium text-slate-800 dark:text-slate-200">
            Sign in to your role workspace or verify a certificate
          </p>
        </div>

        <div className="grid grid-cols-1 sm:grid-cols-2 gap-3 sm:gap-4 text-left">
          {roles.map((role) => {
            const cfg = ROLE_PORTAL_CONFIG[role];
            const meta = PORTAL_META[role];
            return (
              <Link
                key={role}
                href={cfg.loginPath}
                className="group rounded-2xl p-4 sm:p-5 liquid-glass liquid-glass-interactive flex items-center justify-between gap-3.5"
              >
                <div className="flex items-center gap-3.5 min-w-0">
                  <div
                    className={`h-11 w-11 rounded-xl bg-gradient-to-br ${cfg.accentGradient} flex items-center justify-center text-white shadow-lg shrink-0`}
                  >
                    {meta.icon}
                  </div>
                  <div className="min-w-0">
                    <h2 className="text-sm sm:text-base font-extrabold text-slate-900 dark:text-white leading-tight truncate">
                      {meta.title}
                    </h2>
                    <p className="text-xs font-medium text-slate-800 dark:text-slate-200 mt-0.5 truncate">
                      {meta.shortDesc}
                    </p>
                  </div>
                </div>

                <span className="h-8 w-8 rounded-full bg-white/75 dark:bg-white/15 flex items-center justify-center text-slate-900 dark:text-white shrink-0 group-hover:translate-x-0.5 transition-transform shadow-sm">
                  <ArrowRight className="w-4 h-4" />
                </span>
              </Link>
            );
          })}
        </div>

        <div className="flex justify-center pt-1">
          <Link
            href="/verify-certificate?code=CERT-ARGON-2026-PHYS401-0042"
            className="inline-flex items-center gap-2 px-4 py-2.5 rounded-2xl text-xs font-bold text-slate-900 dark:text-cyan-300 liquid-glass liquid-glass-interactive"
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
