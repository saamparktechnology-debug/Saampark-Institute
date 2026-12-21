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
  ADMIN: <ShieldCheck className="w-5 h-5" />,
  STUDENT: <GraduationCap className="w-5 h-5" />,
  TEACHER: <BookOpen className="w-5 h-5" />,
  SUPPORT: <Headphones className="w-5 h-5" />,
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
        }}
        className="pointer-events-none fixed inset-0 animate-bg-drift"
      />
      {/* Animated Liquid Aurora Orbs */}
      <div
        aria-hidden="true"
        className="pointer-events-none fixed -top-24 -left-24 w-96 h-96 rounded-full bg-violet-500/25 blur-3xl animate-aurora-float"
      />
      <div
        aria-hidden="true"
        style={{ animationDelay: '-3s' }}
        className="pointer-events-none fixed -bottom-24 -right-24 w-96 h-96 rounded-full bg-cyan-400/25 blur-3xl animate-aurora-float"
      />
      {/* Contrast-balancing Scrim */}
      <div
        aria-hidden="true"
        className={`pointer-events-none fixed inset-0 transition-colors duration-300 ${
          isDark
            ? 'bg-gradient-to-br from-[#060913]/62 via-[#0B1120]/38 to-[#060913]/68'
            : 'bg-gradient-to-br from-sky-100/20 via-white/10 to-violet-100/20'
        }`}
      />

      <header className="relative z-10 max-w-5xl w-full mx-auto flex items-center justify-between gap-3">
        <div className="flex items-center gap-3 px-3 py-1.5 rounded-2xl liquid-glass">
          <div className="h-9 w-9 rounded-xl bg-gradient-to-br from-violet-600 to-cyan-500 flex items-center justify-center text-white font-extrabold text-sm shadow-lg btn-3d shrink-0">
            SI
          </div>
          <div>
            <span className="font-bold tracking-tight text-sm sm:text-base text-slate-900 dark:text-white block leading-tight">
              Saampark Institute
            </span>
            <span className="text-[11px] font-medium text-slate-800 dark:text-slate-200">
              Learning Portal
            </span>
          </div>
        </div>

        <button
          type="button"
          onClick={toggleTheme}
          aria-label="Toggle Dark or Light Mode"
          className="flex items-center gap-1.5 px-3.5 py-2 rounded-xl text-xs font-semibold text-slate-900 dark:text-white liquid-glass btn-3d cursor-pointer"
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

      <div className="relative z-10 max-w-5xl w-full mx-auto my-auto py-6 sm:py-10 space-y-6">
        <div className="text-center space-y-2 max-w-2xl mx-auto px-4 py-4 rounded-3xl liquid-glass">
          <h1 className="text-2xl sm:text-4xl font-extrabold tracking-tight text-slate-900 dark:text-white">
            Saampark Institute
          </h1>
          <p className="text-xs sm:text-sm font-medium text-slate-800 dark:text-slate-200">
            Select your portal to sign in or verify a certificate.
          </p>
        </div>

        <div className="grid grid-cols-1 sm:grid-cols-2 gap-4 sm:gap-5 text-left">
          {roles.map((role) => {
            const cfg = ROLE_PORTAL_CONFIG[role];
            return (
              <div
                key={role}
                className="rounded-3xl p-5 sm:p-6 liquid-glass card-3d flex flex-col justify-between gap-4"
              >
                <div className="flex items-start gap-3.5">
                  <div
                    className={`h-11 w-11 rounded-2xl bg-gradient-to-br ${cfg.accentGradient} flex items-center justify-center text-white shadow-lg shrink-0 btn-3d`}
                  >
                    {ROLE_ICONS[role]}
                  </div>
                  <div className="min-w-0">
                    <span className="text-[10px] font-bold uppercase tracking-widest text-slate-700 dark:text-slate-300">
                      {cfg.badgeLabel}
                    </span>
                    <h2 className="text-base sm:text-lg font-extrabold text-slate-900 dark:text-white leading-snug">
                      {cfg.portalTitle}
                    </h2>
                    <p className="text-xs font-medium text-slate-800 dark:text-slate-200 mt-1 leading-relaxed">
                      {cfg.portalSubtitle}
                    </p>
                  </div>
                </div>

                <div className="flex items-center justify-between pt-1">
                  <Link
                    href={cfg.loginPath}
                    className={`px-4 py-2 rounded-xl text-xs font-bold text-white bg-gradient-to-r ${cfg.accentGradient} btn-3d inline-flex items-center gap-1.5 whitespace-nowrap`}
                  >
                    Sign In <ArrowRight className="w-3.5 h-3.5" />
                  </Link>
                  <Link
                    href={cfg.dashboardPath}
                    className="text-xs font-bold text-slate-800 dark:text-slate-200 hover:underline whitespace-nowrap"
                  >
                    Dashboard →
                  </Link>
                </div>
              </div>
            );
          })}
        </div>

        <div className="flex justify-center pt-1">
          <Link
            href="/verify-certificate?code=CERT-ARGON-2026-PHYS401-0042"
            className="inline-flex items-center gap-2 px-5 py-2.5 rounded-2xl text-xs font-bold text-slate-900 dark:text-cyan-300 liquid-glass btn-3d"
          >
            <Award className="w-4 h-4 text-cyan-700 dark:text-cyan-400" />
            Verify a Certificate
            <ArrowRight className="w-3.5 h-3.5" />
          </Link>
        </div>
      </div>

      <footer className="relative z-10 max-w-5xl w-full mx-auto flex justify-center pt-2">
        <span className="px-4 py-1.5 rounded-full text-[11px] font-medium text-slate-900 dark:text-slate-200 liquid-glass">
          Saampark Institute Private Limited
        </span>
      </footer>
    </main>
  );
}
