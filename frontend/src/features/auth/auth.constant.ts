import { RolePanelType } from './types/auth.types';

export interface RolePortalMetadata {
  role: RolePanelType;
  loginPath: string;
  dashboardPath: string;
  badgeLabel: string;
  portalTitle: string;
  portalSubtitle: string;
  accentGradient: string;
  demoEmail: string;
}

export const ROLE_PORTAL_CONFIG: Record<RolePanelType, RolePortalMetadata> = {
  ADMIN: {
    role: 'ADMIN',
    loginPath: '/admin/login',
    dashboardPath: '/admin/dashboard',
    badgeLabel: 'ADMIN',
    portalTitle: 'Institute Administration',
    portalSubtitle: 'Manage students, courses, payments, and settings.',
    accentGradient: 'from-emerald-500 to-cyan-500',
    demoEmail: 'admin.jack@institute.edu',
  },
  STUDENT: {
    role: 'STUDENT',
    loginPath: '/student/login',
    dashboardPath: '/student/dashboard',
    badgeLabel: 'STUDENT',
    portalTitle: 'Student Portal',
    portalSubtitle: 'Access courses, live classes, recordings, exams, and wallet.',
    accentGradient: 'from-violet-500 to-cyan-400',
    demoEmail: 'sarah.student@institute.edu',
  },
  TEACHER: {
    role: 'TEACHER',
    loginPath: '/teacher/login',
    dashboardPath: '/teacher/dashboard',
    badgeLabel: 'FACULTY',
    portalTitle: 'Faculty Portal',
    portalSubtitle: 'Manage classes, attendance, assignments, and payouts.',
    accentGradient: 'from-indigo-500 to-violet-500',
    demoEmail: 'prof.david@institute.edu',
  },
  SUPPORT: {
    role: 'SUPPORT',
    loginPath: '/support/login',
    dashboardPath: '/support/dashboard',
    badgeLabel: 'SUPPORT',
    portalTitle: 'Support Desk',
    portalSubtitle: 'Resolve student and faculty tickets and inquiries.',
    accentGradient: 'from-amber-500 to-rose-500',
    demoEmail: 'captain.support@institute.edu',
  },
};
