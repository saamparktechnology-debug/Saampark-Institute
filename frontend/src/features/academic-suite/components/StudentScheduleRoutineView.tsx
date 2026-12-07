'use client';

import React, { useMemo, useState } from 'react';
import Link from 'next/link';
import { RolePanelShell } from '@/features/dashboards/components/RolePanelShell';
import { useLiveClassesQuery } from '@/features/live-learning/hooks/live-learning.hook';
import { useCalendarEventsQuery } from '@/features/operations/hooks/operations.hook';
import { Calendar, Clock, Video } from 'lucide-react';

const WEEKDAYS = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

function getIstWeekdayIndex(iso: string) {
  const d = new Date(iso);
  const day = new Intl.DateTimeFormat('en-US', {
    timeZone: 'Asia/Kolkata',
    weekday: 'short',
  }).format(d);
  return Math.max(0, WEEKDAYS.indexOf(day));
}

function formatIstTime(iso: string) {
  return new Date(iso).toLocaleTimeString('en-IN', {
    timeZone: 'Asia/Kolkata',
    hour: '2-digit',
    minute: '2-digit',
  });
}

export function StudentScheduleRoutineView() {
  const [viewMode, setViewMode] = useState<'routine' | 'timeline'>('routine');
  const { data: liveClasses = [], isLoading: loadingLive } = useLiveClassesQuery();
  const { data: calendarEvents = [], isLoading: loadingCal } = useCalendarEventsQuery();

  const weeklyBuckets = useMemo(() => {
    const buckets: Record<number, typeof liveClasses> = {
      0: [],
      1: [],
      2: [],
      3: [],
      4: [],
      5: [],
      6: [],
    };
    for (const lc of liveClasses) {
      if (lc.status === 'CANCELLED') continue;
      const idx = getIstWeekdayIndex(lc.scheduledStartAt);
      buckets[idx].push(lc);
    }
    return buckets;
  }, [liveClasses]);

  const sortedEvents = useMemo(
    () =>
      [...calendarEvents].sort(
        (a, b) => new Date(a.startsAt).getTime() - new Date(b.startsAt).getTime()
      ),
    [calendarEvents]
  );

  return (
    <RolePanelShell role="STUDENT" activeKey="calendar" title="Class Schedule & Routine">
      <div className="space-y-5">
        <div className="flex flex-wrap items-center justify-between gap-3">
          <div className="flex gap-2">
            <button
              type="button"
              onClick={() => setViewMode('routine')}
              className={`px-3.5 py-2 rounded-lg text-xs font-semibold cursor-pointer ${
                viewMode === 'routine'
                  ? 'bg-cyan-600 text-white'
                  : 'bg-slate-100 dark:bg-slate-800 text-slate-700 dark:text-slate-300'
              }`}
            >
              Weekly Timetable (IST)
            </button>
            <button
              type="button"
              onClick={() => setViewMode('timeline')}
              className={`px-3.5 py-2 rounded-lg text-xs font-semibold cursor-pointer ${
                viewMode === 'timeline'
                  ? 'bg-cyan-600 text-white'
                  : 'bg-slate-100 dark:bg-slate-800 text-slate-700 dark:text-slate-300'
              }`}
            >
              Full Calendar Events ({sortedEvents.length})
            </button>
          </div>
          <span className="text-xs text-slate-500">All times shown in IST (Asia/Kolkata)</span>
        </div>

        {loadingLive || loadingCal ? (
          <div className="py-10 text-center text-sm text-slate-500">Loading schedule...</div>
        ) : viewMode === 'routine' ? (
          <div className="grid grid-cols-1 md:grid-cols-7 gap-3">
            {WEEKDAYS.map((day, idx) => (
              <div
                key={day}
                className="rounded-xl border border-slate-200 dark:border-slate-800 bg-white dark:bg-slate-900/70 p-3 space-y-2 min-h-[200px]"
              >
                <div className="text-xs font-bold uppercase tracking-wider text-cyan-600 dark:text-cyan-400 border-b border-slate-200 dark:border-slate-800 pb-1.5">
                  {day}
                </div>
                {weeklyBuckets[idx].length === 0 ? (
                  <p className="text-[11px] text-slate-400 pt-2">No classes</p>
                ) : (
                  weeklyBuckets[idx].map((lc) => (
                    <div
                      key={lc.id}
                      className="rounded-lg border border-slate-200 dark:border-slate-800 bg-slate-50 dark:bg-slate-950 p-2 space-y-1 text-[11px]"
                    >
                      <div className="font-bold text-slate-900 dark:text-white leading-snug">
                        {lc.title}
                      </div>
                      <div className="font-mono text-cyan-600 dark:text-cyan-400">
                        {lc.courseCode}
                      </div>
                      <div className="text-slate-500 flex items-center gap-1">
                        <Clock className="w-3 h-3" /> {formatIstTime(lc.scheduledStartAt)}
                      </div>
                      <Link
                        href="/student/live-classes"
                        className="inline-flex items-center gap-1 text-emerald-600 dark:text-emerald-400 font-semibold pt-0.5"
                      >
                        <Video className="w-3 h-3" /> Open
                      </Link>
                    </div>
                  ))
                )}
              </div>
            ))}
          </div>
        ) : sortedEvents.length === 0 ? (
          <div className="rounded-xl border border-dashed border-slate-300 dark:border-slate-800 p-8 text-center text-sm text-slate-500">
            No scheduled academic events found.
          </div>
        ) : (
          <div className="space-y-2.5">
            {sortedEvents.map((ev) => (
              <div
                key={ev.id}
                className="rounded-xl border border-slate-200 dark:border-slate-800 bg-white dark:bg-slate-900/70 p-4 flex flex-wrap items-center justify-between gap-3"
              >
                <div className="space-y-1">
                  <div className="flex items-center gap-2 text-[11px]">
                    <span className="px-2 py-0.5 rounded bg-cyan-500/15 text-cyan-700 dark:text-cyan-300 font-semibold">
                      {ev.eventType.replace(/_/g, ' ')}
                    </span>
                    <span className="font-mono text-slate-500">{ev.courseCode}</span>
                  </div>
                  <div className="font-semibold text-sm text-slate-900 dark:text-white">
                    {ev.title}
                  </div>
                </div>
                <div className="text-xs text-slate-500 flex items-center gap-1.5">
                  <Calendar className="w-3.5 h-3.5" />
                  {new Date(ev.startsAt).toLocaleString('en-IN', {
                    timeZone: 'Asia/Kolkata',
                    day: '2-digit',
                    month: 'short',
                    hour: '2-digit',
                    minute: '2-digit',
                  })}
                </div>
              </div>
            ))}
          </div>
        )}
      </div>
    </RolePanelShell>
  );
}
