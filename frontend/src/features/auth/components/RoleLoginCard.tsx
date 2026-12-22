'use client';

import React, { useEffect, useState } from 'react';
import Link from 'next/link';
import { useForm } from 'react-hook-form';
import { z } from 'zod';
import { zodResolver } from '@hookform/resolvers/zod';
import {
  ShieldCheck,
  Lock,
  Mail,
  ArrowRight,
  Sun,
  Moon,
  AlertCircle,
  UserPlus,
  Phone,
  Gift,
  User,
  KeyRound,
  CheckCircle2,
  Smartphone,
  Eye,
  EyeOff,
} from 'lucide-react';
import { RolePanelType } from '../types/auth.types';
import { ROLE_PORTAL_CONFIG } from '../auth.constant';
import {
  useLoginWithOtpMutation,
  useRequestOtpMutation,
  useResetPasswordWithOtpMutation,
  useRoleLoginMutation,
  useStudentRegisterMutation,
} from '../hooks/auth.hook';
import { useTheme } from '@/providers/AppProviders';
import { OutlinedField } from '@/components/ui/OutlinedField';
import { SaamparkLogo } from '@/components/ui/SaamparkLogo';

const ROLE_BG_IMAGES: Record<RolePanelType, string> = {
  STUDENT: '/images/student-bg.jpg',
  TEACHER: '/images/teacher-bg.jpg',
  ADMIN: '/images/admin-bg.jpg',
  SUPPORT: '/images/support-bg.jpg',
};

const loginFormSchema = z.object({
  email: z
    .string()
    .trim()
    .refine(
      (val) => {
        if (val.includes('@')) {
          return /^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(val);
        }
        const digits = val.replace(/\D/g, '');
        return digits.length >= 8 && digits.length <= 15;
      },
      { message: 'Please enter a valid email address or phone number' }
    ),
  password: z.string().min(8, 'Password must be at least 8 characters'),
});

type LoginFormValues = z.infer<typeof loginFormSchema>;

const studentSignupSchema = z.object({
  fullName: z.string().trim().min(2, 'Full name is required').max(150),
  email: z.string().trim().email('Valid email is required'),
  phone: z.string().trim().min(8, 'Valid WhatsApp/mobile number is required').max(20),
  password: z
    .string()
    .min(8, 'At least 8 characters')
    .regex(/[A-Z]/, 'Include at least 1 uppercase letter')
    .regex(/[0-9]/, 'Include at least 1 number'),
  referralCode: z.string().trim().max(32).optional(),
});

type StudentSignupValues = z.infer<typeof studentSignupSchema>;

export function RoleLoginCard({ rolePanel }: { rolePanel: RolePanelType }) {
  const meta = ROLE_PORTAL_CONFIG[rolePanel];
  const { theme, toggleTheme } = useTheme();
  const loginMutation = useRoleLoginMutation();
  const registerMutation = useStudentRegisterMutation();
  const requestOtpMutation = useRequestOtpMutation();
  const resetPasswordOtpMutation = useResetPasswordWithOtpMutation();
  const loginWithOtpMutation = useLoginWithOtpMutation();

  const [authTab, setAuthTab] = useState<'LOGIN' | 'REGISTER' | 'FORGOT_OR_OTP'>('LOGIN');
  const [otpMode, setOtpMode] = useState<'PASSWORD_RESET' | 'OTP_LOGIN'>('PASSWORD_RESET');
  const [resetChannel, setResetChannel] = useState<'EMAIL' | 'PHONE'>('EMAIL');
  const [otpEmail, setOtpEmail] = useState<string>('');
  const [otpCode, setOtpCode] = useState<string>('');
  const [newPassword, setNewPassword] = useState<string>('');
  const [otpStatusBanner, setOtpStatusBanner] = useState<string | null>(null);
  const [devOtpHint, setDevOtpHint] = useState<string | null>(null);
  const [referralInviteBanner, setReferralInviteBanner] = useState<string | null>(null);
  const [showLoginPassword, setShowLoginPassword] = useState<boolean>(false);
  const [showResetPassword, setShowResetPassword] = useState<boolean>(false);
  const [showSignupPassword, setShowSignupPassword] = useState<boolean>(false);

  const isDark = theme === 'dark';

  const {
    register,
    handleSubmit,
    getValues,
    formState: { errors },
  } = useForm<LoginFormValues>({
    resolver: zodResolver(loginFormSchema),
    defaultValues: {
      email: '',
      password: '',
    },
  });

  const signupForm = useForm<StudentSignupValues>({
    resolver: zodResolver(studentSignupSchema),
    defaultValues: {
      fullName: '',
      email: '',
      phone: '',
      password: '',
      referralCode: '',
    },
  });

  // Automatically detect ?ref=ARGON-... or ?referralCode=... or ?tab=REGISTER on /student/login
  useEffect(() => {
    if (typeof window === 'undefined' || rolePanel !== 'STUDENT') return;
    const params = new URLSearchParams(window.location.search);
    const refParam = (params.get('ref') || params.get('referralCode') || '').trim().toUpperCase();
    const tabParam = (params.get('tab') || '').trim().toUpperCase();

    if (refParam) {
      setAuthTab('REGISTER');
      signupForm.setValue('referralCode', refParam);
      setReferralInviteBanner(
        `Referral invitation applied (${refParam}). Create your student account below to link your enrollment reward!`
      );
    } else if (tabParam === 'REGISTER' || tabParam === 'SIGNUP') {
      setAuthTab('REGISTER');
    }
  }, [rolePanel, signupForm]);

  const onSubmitLogin = (values: LoginFormValues) => {
    loginMutation.mutate({
      email: values.email,
      password: values.password,
      rolePanel,
    });
  };

  const onSubmitSignup = (values: StudentSignupValues) => {
    registerMutation.mutate({
      fullName: values.fullName,
      email: values.email,
      phone: values.phone,
      password: values.password,
      referralCode: values.referralCode || undefined,
    });
  };

  const handleRequestOtp = () => {
    setOtpStatusBanner(null);
    setDevOtpHint(null);
    requestOtpMutation.mutate(
      {
        email: otpEmail.trim(),
        rolePanel,
        purpose: otpMode,
      },
      {
        onSuccess: (res) => {
          setOtpStatusBanner(
            `6-digit OTP sent to ${res.email} via ${
              res.channelsDispatched.join(' + ') || 'Email/WhatsApp'
            } (Valid until ${new Date(res.expiresAt).toLocaleTimeString()}).`
          );
          if (res.devOtpPreview) {
            setDevOtpHint(res.devOtpPreview);
            setOtpCode(res.devOtpPreview);
          }
        },
      }
    );
  };

  const handleVerifyOtpAction = (e: React.FormEvent) => {
    e.preventDefault();
    if (otpMode === 'OTP_LOGIN') {
      loginWithOtpMutation.mutate({
        email: otpEmail.trim(),
        rolePanel,
        otp: otpCode.trim(),
      });
    } else {
      resetPasswordOtpMutation.mutate(
        {
          email: otpEmail.trim(),
          rolePanel,
          otp: otpCode.trim(),
          newPassword,
        },
        {
          onSuccess: () => {
            setOtpStatusBanner(
              'Password reset complete! All previous device sessions were revoked. You can now sign in with your new password.'
            );
            setTimeout(() => {
              setAuthTab('LOGIN');
            }, 1400);
          },
        }
      );
    }
  };

  const activeError =
    authTab === 'LOGIN'
      ? loginMutation.error
      : authTab === 'REGISTER'
      ? registerMutation.error
      : requestOtpMutation.error ||
        resetPasswordOtpMutation.error ||
        loginWithOtpMutation.error;
  const isError =
    authTab === 'LOGIN'
      ? loginMutation.isError
      : authTab === 'REGISTER'
      ? registerMutation.isError
      : requestOtpMutation.isError ||
        resetPasswordOtpMutation.isError ||
        loginWithOtpMutation.isError;

  return (
    <div
      style={{
        backgroundColor: isDark ? '#090D16' : '#E2E8F0',
        color: isDark ? '#F8FAFC' : '#0F172A',
      }}
      className="relative min-h-screen flex flex-col justify-between transition-colors duration-300 p-5 sm:p-6 overflow-hidden"
    >
      {/* Animated Role-Specific Background Image Layer */}
      <div
        aria-hidden="true"
        style={{
          backgroundImage: `url('${ROLE_BG_IMAGES[rolePanel]}')`,
          backgroundSize: 'cover',
          backgroundPosition: 'center',
        }}
        className="pointer-events-none fixed inset-0 animate-bg-drift"
      />
      {/* Subtle Scrim (keeps background sharp & un-frosted in both Light and Dark modes) */}
      <div
        aria-hidden="true"
        className={`pointer-events-none fixed inset-0 transition-colors duration-300 ${
          isDark ? 'bg-[#060913]/50' : 'bg-slate-900/12'
        }`}
      />
      <header className="relative z-10 max-w-6xl w-full mx-auto flex items-center justify-between gap-3">
        <div className="flex items-center gap-3 px-3 py-1.5 rounded-2xl liquid-glass">
          <SaamparkLogo className="h-9 w-9" />
          <div>
            <span className="font-bold tracking-tight text-sm sm:text-base text-slate-900 dark:text-white block leading-tight">
              Saampark Institute LMS
            </span>
            <span className="block text-[11px] font-medium text-slate-800 dark:text-slate-200">
              Online Learning &amp; Academic Portal
            </span>
          </div>
        </div>

        <div className="flex items-center gap-3">
          <nav
            style={{
              backgroundColor: isDark ? '#111827' : '#FFFFFF',
              borderColor: isDark ? '#1E293B' : '#CBD5E1',
            }}
            className="hidden md:flex items-center gap-1 border rounded-xl p-1 text-xs"
          >
            {(['ADMIN', 'STUDENT', 'TEACHER', 'SUPPORT'] as RolePanelType[]).map((r) => (
              <Link
                key={r}
                href={ROLE_PORTAL_CONFIG[r].loginPath}
                className={`px-3 py-1.5 rounded-lg font-medium transition ${
                  r === rolePanel
                    ? isDark
                      ? 'bg-white text-slate-900'
                      : 'bg-slate-900 text-white'
                    : 'text-slate-500 hover:text-slate-900 dark:hover:text-white'
                }`}
              >
                {r} Login
              </Link>
            ))}
          </nav>

          <button
            type="button"
            onClick={toggleTheme}
            aria-label="Toggle Dark or Light Mode"
            style={{
              backgroundColor: isDark ? '#1E293B' : '#FFFFFF',
              borderColor: isDark ? '#334155' : '#CBD5E1',
              color: isDark ? '#F8FAFC' : '#0F172A',
            }}
            className="flex items-center gap-1.5 px-3 py-2 rounded-xl border text-xs font-semibold shadow-sm hover:opacity-90 transition cursor-pointer"
          >
            {isDark ? (
              <>
                <Sun className="w-4 h-4 text-amber-400" />
                <span>Light Mode</span>
              </>
            ) : (
              <>
                <Moon className="w-4 h-4 text-indigo-600" />
                <span>Dark Mode</span>
              </>
            )}
          </button>
        </div>
      </header>

      <main className="relative z-10 my-auto max-w-md w-full mx-auto py-6">
        <div
          style={{
            color: isDark ? '#F8FAFC' : '#0F172A',
          }}
          className="rounded-3xl liquid-glass p-7 sm:p-8 transition-all duration-300"
        >
          <div
            style={{
              backgroundColor: isDark ? '#1E293B' : '#F1F5F9',
              color: isDark ? '#E2E8F0' : '#334155',
            }}
            className="inline-flex items-center gap-2 px-3 py-1 rounded-full text-xs font-semibold mb-4"
          >
            <ShieldCheck className="w-3.5 h-3.5 text-emerald-500" />
            {meta.badgeLabel}
          </div>

          <h1 className="text-2xl font-extrabold tracking-tight text-slate-950 dark:text-white mb-1.5">{meta.portalTitle}</h1>
          <p className="text-sm font-semibold text-slate-800 dark:text-slate-200 mb-5">{meta.portalSubtitle}</p>

          {/* Top Mode Switcher: Password Login / Student Sign Up / Forgot Password & OTP Login */}
          <div
            className={`grid ${
              rolePanel === 'STUDENT' ? 'grid-cols-3' : 'grid-cols-2'
            } gap-1.5 p-1 rounded-xl bg-slate-100 dark:bg-slate-900 border border-slate-200 dark:border-slate-800 mb-5 text-xs`}
          >
            <button
              type="button"
              onClick={() => setAuthTab('LOGIN')}
              className={`py-2 px-2.5 rounded-lg font-bold transition cursor-pointer ${
                authTab === 'LOGIN'
                  ? 'bg-gradient-to-r from-violet-500 to-cyan-500 text-white shadow'
                  : 'text-slate-500'
              }`}
            >
              Password Login
            </button>

            {rolePanel === 'STUDENT' && (
              <button
                type="button"
                onClick={() => setAuthTab('REGISTER')}
                className={`py-2 px-2.5 rounded-lg font-bold transition flex items-center justify-center gap-1 cursor-pointer ${
                  authTab === 'REGISTER'
                    ? 'bg-gradient-to-r from-emerald-500 to-cyan-500 text-white shadow'
                    : 'text-slate-500'
                }`}
              >
                <UserPlus className="w-3.5 h-3.5" /> Sign Up
              </button>
            )}

            <button
              type="button"
              onClick={() => {
                const currentEmail = getValues('email');
                if (currentEmail) setOtpEmail(currentEmail);
                setAuthTab('FORGOT_OR_OTP');
              }}
              className={`py-2 px-2.5 rounded-lg font-bold transition flex items-center justify-center gap-1 cursor-pointer ${
                authTab === 'FORGOT_OR_OTP'
                  ? 'bg-gradient-to-r from-amber-500 to-orange-500 text-slate-950 shadow'
                  : 'text-slate-500'
              }`}
            >
              <KeyRound className="w-3.5 h-3.5" /> OTP / Reset
            </button>
          </div>

          {referralInviteBanner && authTab === 'REGISTER' && (
            <div className="mb-5 p-3.5 rounded-xl bg-emerald-500/15 border border-emerald-500/40 text-emerald-600 dark:text-emerald-300 text-xs flex items-start gap-2.5">
              <Gift className="w-4 h-4 shrink-0 mt-0.5 text-emerald-500" />
              <span>{referralInviteBanner}</span>
            </div>
          )}

          {isError && (
            <div className="mb-5 p-3.5 rounded-xl bg-rose-500/10 border border-rose-500/30 text-rose-600 dark:text-rose-300 text-xs flex items-start gap-2.5">
              <AlertCircle className="w-4 h-4 shrink-0 mt-0.5" />
              <span>
                {(activeError as { message?: string })?.message ||
                  'Authentication failed. Verify your credentials.'}
              </span>
            </div>
          )}

          {authTab === 'LOGIN' && (
            <form onSubmit={handleSubmit(onSubmitLogin)} className="space-y-4" noValidate>
              <div>
                <OutlinedField
                  label="Email / Phone Number"
                  icon={<Mail className="w-4 h-4" />}
                  accentColor="violet"
                >
                  <input
                    type="text"
                    {...register('email')}
                    className="outlined-input"
                    placeholder={`${meta.demoEmail} or +919876543210`}
                  />
                </OutlinedField>
                {errors.email && (
                  <p className="text-xs text-rose-500 mt-1">{errors.email.message}</p>
                )}
              </div>

              <div>
                <OutlinedField
                  label="Password"
                  icon={<Lock className="w-4 h-4" />}
                  accentColor="violet"
                  rightElement={
                    <button
                      type="button"
                      onClick={() => setShowLoginPassword((prev) => !prev)}
                      aria-label={showLoginPassword ? 'Hide password' : 'Show password'}
                      className="p-1 rounded-lg text-slate-400 hover:text-slate-700 dark:hover:text-slate-200 cursor-pointer transition"
                    >
                      {showLoginPassword ? (
                        <EyeOff className="w-4 h-4" />
                      ) : (
                        <Eye className="w-4 h-4" />
                      )}
                    </button>
                  }
                >
                  <input
                    type={showLoginPassword ? 'text' : 'password'}
                    {...register('password')}
                    className="outlined-input"
                    placeholder="••••••••••••"
                  />
                </OutlinedField>
                <div className="flex items-center justify-between mt-1.5">
                  <div>
                    {errors.password && (
                      <p className="text-xs text-rose-500">{errors.password.message}</p>
                    )}
                  </div>
                  <button
                    type="button"
                    onClick={() => {
                      const currentEmail = getValues('email');
                      if (currentEmail) setOtpEmail(currentEmail);
                      setOtpMode('PASSWORD_RESET');
                      setAuthTab('FORGOT_OR_OTP');
                    }}
                    className="text-xs font-bold text-indigo-800 dark:text-cyan-400 hover:underline cursor-pointer"
                  >
                    Forgot Password / Login via OTP?
                  </button>
                </div>
              </div>

              <button
                type="submit"
                disabled={loginMutation.isPending}
                className={`w-full py-2.5 px-4 rounded-xl font-semibold text-sm text-white bg-gradient-to-r ${meta.accentGradient} hover:opacity-95 transition flex items-center justify-center gap-2 shadow-lg cursor-pointer`}
              >
                {loginMutation.isPending
                  ? 'Verifying Role & Session...'
                  : `Sign In to ${meta.role} Panel`}
                <ArrowRight className="w-4 h-4" />
              </button>
            </form>
          )}

          {authTab === 'FORGOT_OR_OTP' && (
            <form onSubmit={handleVerifyOtpAction} className="space-y-3.5 text-xs">
              <div className="grid grid-cols-2 gap-1.5 p-1 rounded-xl bg-slate-100 dark:bg-slate-950 border border-slate-200 dark:border-slate-800">
                <button
                  type="button"
                  onClick={() => setOtpMode('PASSWORD_RESET')}
                  className={`py-1.5 px-2 rounded-lg font-bold cursor-pointer ${
                    otpMode === 'PASSWORD_RESET'
                      ? 'bg-indigo-600 text-white'
                      : 'text-slate-400'
                  }`}
                >
                  Reset Password via OTP
                </button>
                <button
                  type="button"
                  onClick={() => setOtpMode('OTP_LOGIN')}
                  className={`py-1.5 px-2 rounded-lg font-bold cursor-pointer ${
                    otpMode === 'OTP_LOGIN'
                      ? 'bg-emerald-600 text-white'
                      : 'text-slate-400'
                  }`}
                >
                  Sign In with 6-Digit OTP
                </button>
              </div>

              {otpMode === 'PASSWORD_RESET' && (
                <div className="grid grid-cols-2 gap-2">
                  <button
                    type="button"
                    onClick={() => setResetChannel('EMAIL')}
                    className={`flex items-center justify-center gap-1.5 py-2 px-2.5 rounded-xl border font-bold transition cursor-pointer ${
                      resetChannel === 'EMAIL'
                        ? 'bg-cyan-600 text-white border-cyan-500 shadow-sm'
                        : 'bg-white/70 dark:bg-slate-900/70 text-slate-700 dark:text-slate-300 border-slate-300 dark:border-slate-700'
                    }`}
                  >
                    <Mail className="w-3.5 h-3.5" />
                    <span>Email OTP</span>
                  </button>
                  <button
                    type="button"
                    onClick={() => setResetChannel('PHONE')}
                    className={`flex items-center justify-center gap-1.5 py-2 px-2.5 rounded-xl border font-bold transition cursor-pointer ${
                      resetChannel === 'PHONE'
                        ? 'bg-emerald-600 text-white border-emerald-500 shadow-sm'
                        : 'bg-white/70 dark:bg-slate-900/70 text-slate-700 dark:text-slate-300 border-slate-300 dark:border-slate-700'
                    }`}
                  >
                    <Phone className="w-3.5 h-3.5" />
                    <span>Phone / WhatsApp OTP</span>
                  </button>
                </div>
              )}

              <div className="flex flex-col sm:flex-row gap-2 items-stretch sm:items-end">
                <OutlinedField
                  label={
                    otpMode === 'PASSWORD_RESET'
                      ? resetChannel === 'EMAIL'
                        ? 'Registered Email'
                        : 'Registered Phone Number'
                      : 'Registered Email / Phone'
                  }
                  icon={
                    otpMode === 'PASSWORD_RESET' && resetChannel === 'PHONE' ? (
                      <Phone className="w-3.5 h-3.5" />
                    ) : (
                      <Mail className="w-3.5 h-3.5" />
                    )
                  }
                  accentColor="cyan"
                  className="flex-1"
                >
                  <input
                    type="text"
                    required
                    value={otpEmail}
                    onChange={(e) => setOtpEmail(e.target.value)}
                    placeholder={
                      otpMode === 'PASSWORD_RESET' && resetChannel === 'PHONE'
                        ? '+919876543210'
                        : `${meta.demoEmail} or +919876543210`
                    }
                    className="outlined-input text-xs"
                  />
                </OutlinedField>
                <button
                  type="button"
                  disabled={!otpEmail.trim() || requestOtpMutation.isPending}
                  onClick={handleRequestOtp}
                  className="px-3.5 py-3 rounded-xl font-bold bg-cyan-600 text-white shrink-0 cursor-pointer btn-3d"
                >
                  {requestOtpMutation.isPending ? 'Sending...' : 'Send 6-Digit OTP'}
                </button>
              </div>

              {otpStatusBanner && (
                <div className="p-3 rounded-xl bg-emerald-500/15 border border-emerald-500/30 text-emerald-400 space-y-1">
                  <p className="font-semibold flex items-center gap-1.5">
                    <CheckCircle2 className="w-4 h-4 shrink-0" />
                    <span>{otpStatusBanner}</span>
                  </p>
                  {devOtpHint && (
                    <p className="font-mono text-[11px] text-amber-300">
                      Dev/Sandbox OTP Preview: <strong>{devOtpHint}</strong> (auto-filled below)
                    </p>
                  )}
                </div>
              )}

              <OutlinedField
                label="6-Digit OTP"
                icon={<KeyRound className="w-3.5 h-3.5" />}
                accentColor="amber"
              >
                <input
                  type="text"
                  required
                  maxLength={6}
                  value={otpCode}
                  onChange={(e) => setOtpCode(e.target.value.replace(/\D/g, ''))}
                  placeholder="Enter 6-digit OTP (e.g. 482910)"
                  className="outlined-input font-mono text-base tracking-widest"
                />
              </OutlinedField>

              {otpMode === 'PASSWORD_RESET' && (
                <OutlinedField
                  label="New Password"
                  icon={<Lock className="w-3.5 h-3.5" />}
                  accentColor="amber"
                  rightElement={
                    <button
                      type="button"
                      onClick={() => setShowResetPassword((prev) => !prev)}
                      aria-label={showResetPassword ? 'Hide password' : 'Show password'}
                      className="p-1 rounded-lg text-slate-400 hover:text-slate-700 dark:hover:text-slate-200 cursor-pointer transition"
                    >
                      {showResetPassword ? (
                        <EyeOff className="w-3.5 h-3.5" />
                      ) : (
                        <Eye className="w-3.5 h-3.5" />
                      )}
                    </button>
                  }
                >
                  <input
                    type={showResetPassword ? 'text' : 'password'}
                    required
                    value={newPassword}
                    onChange={(e) => setNewPassword(e.target.value)}
                    placeholder="Min 8 chars, 1 uppercase, 1 number"
                    className="outlined-input text-xs"
                  />
                </OutlinedField>
              )}

              <button
                type="submit"
                disabled={
                  otpCode.length !== 6 ||
                  resetPasswordOtpMutation.isPending ||
                  loginWithOtpMutation.isPending
                }
                className="w-full py-2.5 px-4 rounded-xl font-bold text-sm text-white bg-gradient-to-r from-amber-500 to-orange-500 hover:opacity-95 transition cursor-pointer disabled:opacity-50"
              >
                {otpMode === 'OTP_LOGIN'
                  ? loginWithOtpMutation.isPending
                    ? 'Verifying OTP & Signing In...'
                    : `Verify OTP & Sign In to ${meta.role} Panel →`
                  : resetPasswordOtpMutation.isPending
                  ? 'Resetting Password & Revoking Old Sessions...'
                  : 'Verify OTP & Reset Password'}
              </button>
            </form>
          )}

          {authTab === 'REGISTER' && rolePanel === 'STUDENT' && (
            <form
              onSubmit={signupForm.handleSubmit(onSubmitSignup)}
              className="space-y-3.5"
              noValidate
            >
              <div>
                <OutlinedField
                  label="Full Legal Name"
                  icon={<User className="w-4 h-4" />}
                  accentColor="emerald"
                >
                  <input
                    type="text"
                    {...signupForm.register('fullName')}
                    placeholder="e.g. Ananya Chatterjee"
                    className="outlined-input text-xs"
                  />
                </OutlinedField>
                <p className="text-[10px] text-slate-500 mt-1">
                  Note: Once registered, your legal name can only be modified by an Administrator.
                </p>
                {signupForm.formState.errors.fullName && (
                  <p className="text-[11px] text-rose-500 mt-0.5">
                    {signupForm.formState.errors.fullName.message}
                  </p>
                )}
              </div>

              <div>
                <OutlinedField
                  label="Email Address"
                  icon={<Mail className="w-4 h-4" />}
                  accentColor="emerald"
                >
                  <input
                    type="email"
                    {...signupForm.register('email')}
                    placeholder="student.name@institute.edu.in"
                    className="outlined-input text-xs"
                  />
                </OutlinedField>
                {signupForm.formState.errors.email && (
                  <p className="text-[11px] text-rose-500 mt-0.5">
                    {signupForm.formState.errors.email.message}
                  </p>
                )}
              </div>

              <div className="grid grid-cols-1 sm:grid-cols-2 gap-3">
                <OutlinedField
                  label="WhatsApp Number"
                  icon={<Phone className="w-3.5 h-3.5" />}
                  accentColor="emerald"
                >
                  <input
                    type="text"
                    {...signupForm.register('phone')}
                    placeholder="+91-9876543210"
                    className="outlined-input text-xs"
                  />
                </OutlinedField>

                <OutlinedField
                  label="Referral Code (Optional)"
                  icon={<Gift className="w-3.5 h-3.5 text-emerald-400" />}
                  accentColor="emerald"
                >
                  <input
                    type="text"
                    {...signupForm.register('referralCode')}
                    placeholder="ARGON-SARAH42"
                    className="outlined-input text-xs font-mono"
                  />
                </OutlinedField>
              </div>

              <div>
                <OutlinedField
                  label="Create Password"
                  icon={<Lock className="w-4 h-4" />}
                  accentColor="emerald"
                  rightElement={
                    <button
                      type="button"
                      onClick={() => setShowSignupPassword((prev) => !prev)}
                      aria-label={showSignupPassword ? 'Hide password' : 'Show password'}
                      className="p-1 rounded-lg text-slate-400 hover:text-slate-700 dark:hover:text-slate-200 cursor-pointer transition"
                    >
                      {showSignupPassword ? (
                        <EyeOff className="w-4 h-4" />
                      ) : (
                        <Eye className="w-4 h-4" />
                      )}
                    </button>
                  }
                >
                  <input
                    type={showSignupPassword ? 'text' : 'password'}
                    {...signupForm.register('password')}
                    placeholder="Min 8 chars, 1 uppercase, 1 digit"
                    className="outlined-input text-xs"
                  />
                </OutlinedField>
                {signupForm.formState.errors.password && (
                  <p className="text-[11px] text-rose-500 mt-0.5">
                    {signupForm.formState.errors.password.message}
                  </p>
                )}
              </div>

              <button
                type="submit"
                disabled={registerMutation.isPending}
                className="w-full py-2.5 px-4 rounded-xl font-bold text-sm text-white bg-gradient-to-r from-emerald-500 to-cyan-500 hover:opacity-95 transition flex items-center justify-center gap-2 shadow-lg cursor-pointer"
              >
                {registerMutation.isPending
                  ? 'Provisioning Student Account & Wallet...'
                  : 'Create Student Account & Start Onboarding →'}
              </button>
            </form>
          )}

          <div
            style={{ borderColor: isDark ? 'rgba(255,255,255,0.14)' : 'rgba(15,23,42,0.15)' }}
            className="mt-6 pt-5 border-t flex flex-wrap items-center justify-between gap-2 text-xs text-slate-900 dark:text-slate-200"
          >
            <span className="font-semibold">Secure Role-Based Session</span>
            <Link
              href={meta.dashboardPath}
              className="font-bold text-violet-900 dark:text-violet-300 hover:underline whitespace-nowrap"
            >
              Open {meta.role} Dashboard →
            </Link>
          </div>
        </div>
      </main>

      <footer className="relative z-10 max-w-6xl w-full mx-auto flex justify-center">
        <span className="px-4 py-1.5 rounded-full text-xs font-medium text-slate-900 dark:text-slate-200 liquid-glass">
          Saampark Institute Private Limited • Academic Portal • IST (Asia/Kolkata)
        </span>
      </footer>
    </div>
  );
}
