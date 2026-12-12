'use client';

import React, { useEffect, useRef, useState } from 'react';
import { Image as ImageIcon, Upload, X } from 'lucide-react';

export interface CourseCoverUploadPayload {
  coverImageBase64: string;
  coverImageFileName: string;
  coverImageMimeType: 'image/png' | 'image/jpeg' | 'image/webp';
}

export function resolveCourseCoverUrl(thumbnailUrl?: string | null): string | null {
  if (!thumbnailUrl) return null;
  if (thumbnailUrl.startsWith('http://') || thumbnailUrl.startsWith('https://') || thumbnailUrl.startsWith('data:')) {
    return thumbnailUrl;
  }
  const apiBase = (process.env.NEXT_PUBLIC_API_BASE_URL || process.env.NEXT_PUBLIC_API_URL || 'http://localhost:4000/api/v1').replace(
    /\/api\/v1\/?$/,
    ''
  );
  return `${apiBase}${thumbnailUrl.startsWith('/') ? thumbnailUrl : `/${thumbnailUrl}`}`;
}

export function CourseCoverImage({
  thumbnailUrl,
  title,
  code,
  className = 'w-full aspect-video rounded-xl',
}: {
  thumbnailUrl?: string | null;
  title: string;
  code: string;
  className?: string;
}) {
  const [imgError, setImgError] = useState(false);
  useEffect(() => {
    setImgError(false);
  }, [thumbnailUrl]);
  const src = resolveCourseCoverUrl(thumbnailUrl);

  if (src && !imgError) {
    return (
      <img
        src={src}
        alt={title}
        onError={() => setImgError(true)}
        className={`${className} object-cover border border-slate-200 dark:border-slate-800`}
      />
    );
  }

  return (
    <div
      className={`${className} bg-gradient-to-br from-slate-900 via-indigo-950 to-cyan-950 border border-slate-200 dark:border-slate-800 flex flex-col items-center justify-center text-center p-3 select-none`}
    >
      <ImageIcon className="w-6 h-6 text-cyan-400/80 mb-1" />
      <span className="text-[11px] font-mono font-bold text-cyan-300 tracking-wider">{code}</span>
    </div>
  );
}

export function CourseCoverUploadInput({
  value,
  onChange,
  label = 'Course Cover Picture (PNG / JPG / WebP, max 5 MB)',
}: {
  value: CourseCoverUploadPayload | null;
  onChange: (next: CourseCoverUploadPayload | null) => void;
  label?: string;
}) {
  const inputRef = useRef<HTMLInputElement | null>(null);
  const [error, setError] = useState<string | null>(null);

  const handleFile = (e: React.ChangeEvent<HTMLInputElement>) => {
    const file = e.target.files?.[0];
    if (!file) return;
    setError(null);

    const allowed = ['image/png', 'image/jpeg', 'image/webp'];
    if (!allowed.includes(file.type)) {
      setError('Only PNG, JPEG, or WebP images are supported.');
      return;
    }
    if (file.size > 5 * 1024 * 1024) {
      setError('Cover picture must be under 5 MB.');
      return;
    }

    const reader = new FileReader();
    reader.onload = () => {
      onChange({
        coverImageBase64: String(reader.result || ''),
        coverImageFileName: file.name,
        coverImageMimeType: file.type as 'image/png' | 'image/jpeg' | 'image/webp',
      });
    };
    reader.readAsDataURL(file);
  };

  return (
    <div className="space-y-2">
      <label className="block text-xs font-semibold">{label}</label>
      <input
        ref={inputRef}
        type="file"
        accept="image/png,image/jpeg,image/webp"
        onChange={handleFile}
        className="hidden"
      />
      {value ? (
        <div className="relative rounded-xl overflow-hidden border border-slate-300 dark:border-slate-700 max-w-xs">
          <img
            src={value.coverImageBase64}
            alt="Course cover preview"
            className="w-full aspect-video object-cover"
          />
          <button
            type="button"
            onClick={() => {
              onChange(null);
              if (inputRef.current) inputRef.current.value = '';
            }}
            className="absolute top-2 right-2 p-1 rounded-full bg-black/70 text-white hover:bg-rose-600 cursor-pointer"
            title="Remove cover"
          >
            <X className="w-3.5 h-3.5" />
          </button>
        </div>
      ) : (
        <button
          type="button"
          onClick={() => inputRef.current?.click()}
          className="w-full px-3 py-2.5 rounded-xl border border-dashed border-slate-300 dark:border-slate-700 hover:border-cyan-500 text-xs font-semibold text-slate-600 dark:text-slate-300 inline-flex items-center justify-center gap-2 cursor-pointer"
        >
          <Upload className="w-4 h-4 text-cyan-500" /> Upload Cover Picture
        </button>
      )}
      {error && <p className="text-[11px] text-rose-500">{error}</p>}
    </div>
  );
}

export function QuickChangeCoverButton({
  onSelectFile,
  isUploading,
}: {
  onSelectFile: (payload: CourseCoverUploadPayload) => void;
  isUploading?: boolean;
}) {
  const inputRef = useRef<HTMLInputElement | null>(null);

  const handleFile = (e: React.ChangeEvent<HTMLInputElement>) => {
    const file = e.target.files?.[0];
    if (!file) return;
    if (!['image/png', 'image/jpeg', 'image/webp'].includes(file.type) || file.size > 5 * 1024 * 1024) {
      return;
    }
    const reader = new FileReader();
    reader.onload = () => {
      onSelectFile({
        coverImageBase64: String(reader.result || ''),
        coverImageFileName: file.name,
        coverImageMimeType: file.type as 'image/png' | 'image/jpeg' | 'image/webp',
      });
      if (inputRef.current) inputRef.current.value = '';
    };
    reader.readAsDataURL(file);
  };

  return (
    <>
      <input
        ref={inputRef}
        type="file"
        accept="image/png,image/jpeg,image/webp"
        onChange={handleFile}
        className="hidden"
      />
      <button
        type="button"
        disabled={isUploading}
        onClick={() => inputRef.current?.click()}
        className="px-2.5 py-1.5 rounded-xl text-xs font-semibold border border-slate-300 dark:border-slate-700 hover:bg-slate-100 dark:hover:bg-slate-800 inline-flex items-center gap-1 cursor-pointer disabled:opacity-50"
      >
        <Upload className="w-3.5 h-3.5 text-cyan-500" />
        {isUploading ? 'Uploading...' : 'Cover'}
      </button>
    </>
  );
}
