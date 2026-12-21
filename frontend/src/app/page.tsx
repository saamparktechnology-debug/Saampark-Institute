'use client';

import Link from 'next/link';
import { Sun, Moon, ShieldCheck, ArrowRight } from 'lucide-react';
import { ROLE_PORTAL_CONFIG } from '@/features/auth';
import { RolePanelType } from '@/features/auth/types/auth.types';
import { useTheme } from '@/providers/AppProviders';

export default function HomePage() {
  const roles: RolePanelType[] = ['ADMIN', 'STUDENT', 'TEACHER', 'SUPPORT'];
  const { theme, toggleTheme } = useTheme();
  const isDark = theme === 'dark';

  return (
    <main
      style={{
        backgroundColor: isDark ? '#090D16' : '#F1F5F9',
        color: isDark ? '#F8FAFC' : '#0F172A',
      }}
      className="min-h-screen flex flex-col justify-between p-5 sm:p-8 transition-colors duration-300"
    >
      <header className="max-w-5xl w-full mx-auto flex items-center justify-between gap-4">
        <div className="flex items-center gap-3">
          <div className="h-10 w-10 rounded-xl bg-gradient-to-br from-violet-600 to-cyan-500 flex items-center justify-center text-white font-extrabold text-sm shadow-lg btn-3d shrink-0">
            SI
          </div>
          <div>
            <span className="font-bold tracking-tight text-base sm:text-lg block leading-tight">
              Saampark Institute
            </span>
            <span className="text-[11px] text-slate-500 dark:text-slate-400">
              Online Learning &amp; Academic Portal
            </span>
          </div>
        </div>

        <button
          type="button"
          onClick={toggleTheme}
          aria-label="Toggle Dark or Light Mode"
          style={{
            backgroundColor: isDark ? '#1E293B' : '#FFFFFF',
            borderColor: isDark ? '#334155' : '#CBD5E1',
            color: isDark ? '#F8FAFC' : '#0F172A',
          }}
          className="flex items-center gap-1.5 px-3 py-2 rounded-xl border text-xs font-semibold btn-3d cursor-pointer"
        >
          {isDark ? (
            <>
              <Sun className="w-3.5 h-3.5 text-amber-400" />
              <span>Light</span>
            </>
          ) : (
            <>
              <Moon className="w-3.5 h-3.5 text-indigo-600" />
              <span>Dark</span>
            </>
          )}
        </button>
      </header>

      <div className="max-w-5xl w-full mx-auto text-center space-y-6 py-8">
        <span className="inline-flex items-center gap-1.5 px-3.5 py-1 rounded-full text-xs font-bold uppercase tracking-widest bg-emerald-500/15 text-emerald-600 dark:text-emerald-400 border border-emerald-500/30">
          <ShieldCheck className="w-3.5 h-3.5" /> Unified Role-Based Learning Platform
        </span>
        <h1 className="text-3xl sm:text-5xl font-extrabold tracking-tight">
          Saampark Institute Private Limited
        </h1>
        <p className="text-sm sm:text-base text-slate-600 dark:text-slate-400 max-w-2xl mx-auto">
          Choose your portal below to sign in, open your dashboard, or publicly verify an issued course completion certificate.
        </p>

        <div className="grid grid-cols-1 sm:grid-cols-2 gap-5 pt-3 text-left">
          {roles.map((role) => {
            const cfg = ROLE_PORTAL_CONFIG[role];
            return (
              <div
                key={role}
                style={{
                  backgroundColor: isDark ? '#111827' : '#FFFFFF',
                  borderColor: isDark ? '#1E293B' : '#E2E8F0',
                }}
                className="rounded-2xl border p-6 card-3d flex flex-col justify-between gap-5"
              >
                <div>
                  <span className="inline-block px-2.5 py-0.5 rounded-full text-[10px] font-bold uppercase tracking-wider bg-slate-100 dark:bg-slate-800 text-slate-600 dark:text-slate-300">
                    {cfg.badgeLabel}
                  </span>
                  <h2 className="text-lg font-extrabold mt-2.5">{cfg.portalTitle}</h2>
                  <p className="text-xs text-slate-500 dark:text-slate-400 mt-1.5 leading-relaxed">
                    {cfg.portalSubtitle}
                  </p>
                </div>
                <div className="flex flex-wrap items-center gap-2.5">
                  <Link
                    href={cfg.loginPath}
                    className={`px-4 py-2 rounded-xl text-xs font-bold text-white bg-gradient-to-r ${cfg.accentGradient} btn-3d inline-flex items-center gap-1.5 whitespace-nowrap`}
                  >
                    Sign In <ArrowRight className="w-3.5 h-3.5" />
                  </Link>
                  <Link
                    href={cfg.dashboardPath}
                    style={{
                      borderColor: isDark ? '#334155' : '#CBD5E1',
                    }}
                    className="px-4 py-2 rounded-xl text-xs font-semibold border hover:bg-slate-100 dark:hover:bg-slate-800 transition whitespace-nowrap"
                  >
                    Open Dashboard
                  </Link>
                </div>
              </div>
            );
          })}
        </div>

        <div className="pt-3">
          <Link
            href="/verify-certificate?code=CERT-ARGON-2026-PHYS401-0042"
            className="inline-flex items-center gap-2 px-5 py-2.5 rounded-xl text-xs font-bold bg-cyan-500/15 text-cyan-600 dark:text-cyan-400 border border-cyan-500/30 hover:bg-cyan-500/25 transition btn-3d"
          >
            <ShieldCheck className="w-4 h-4" /> Public Certificate Verification Portal
            <ArrowRight className="w-3.5 h-3.5" />
          </Link>
        </div>
      </div>

      <footer className="max-w-5xl w-full mx-auto text-center text-xs text-slate-500 pt-4">
        Saampark Institute Private Limited • Academic &amp; Live Learning Platform
      </footer>
    </main>
  );
}
