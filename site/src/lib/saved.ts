'use client';
import { useSyncExternalStore } from 'react';

// What a visitor saved, kept in this browser only (the client, 16 Dec: no
// account needed). Nothing is sent anywhere.

export type Saved = { id: string; href: string; name: string; kind: string; image: string | null;
  /** Its image is a photograph (a story's), not a logo to show whole. */
  photo?: boolean };
const KEY = 'modiin4u-saved';
const EVENT = 'modiin4u-saved-changed';
const NONE: Saved[] = [];
const MOST = 200;

let raw: string | null = null;
let list: Saved[] = NONE;

function read(): Saved[] {
  let next: string | null = null;
  try { next = localStorage.getItem(KEY); } catch { /* a browser that keeps nothing */ return list; }
  if (next === raw) return list;
  raw = next;
  try {
    const v = JSON.parse(next ?? '[]') as Saved[];
    // The address is drawn as a link: only the site's own pages.
    list = Array.isArray(v) ? v.filter((s) => s && typeof s.id === 'string' && typeof s.name === 'string' && typeof s.href === 'string' && /^\/(?!\/)/.test(s.href)) : NONE;
  } catch { list = NONE; }
  return list;
}

function subscribe(listener: () => void) {
  window.addEventListener(EVENT, listener);
  window.addEventListener('storage', listener);
  return () => { window.removeEventListener(EVENT, listener); window.removeEventListener('storage', listener); };
}

export const useSaved = () => useSyncExternalStore(subscribe, read, () => NONE);

/** Saves it, or takes it out; whether it is saved now, or null when this
 *  browser keeps nothing (a private window). */
export function toggleSaved(item: Saved): boolean | null {
  const have = read();
  const on = !have.some((s) => s.id === item.id);
  try {
    localStorage.setItem(KEY, JSON.stringify(on ? [item, ...have].slice(0, MOST) : have.filter((s) => s.id !== item.id)));
  } catch { return null; }
  window.dispatchEvent(new Event(EVENT));
  return on;
}
