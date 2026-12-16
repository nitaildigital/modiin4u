'use client';
import { useSyncExternalStore } from 'react';

// What this browser remembers of what its reader did on the articles (the
// client, 16 Dec: reacting and voting take no account, one per device): a
// random id made at the first tap, the reaction to each story, the answer to
// each poll, and the name last signed on a comment or a review. Nothing is
// kept before the reader does one of these.

type Own = { device?: string; name?: string; react?: Record<string, string>; vote?: Record<string, string> };
const KEY = 'modiin4u-own';
const EVENT = 'modiin4u-own-changed';
const NONE: Own = {};
/** Stories remembered; the oldest go first. */
const MOST = 300;

let raw: string | null = null;
let own: Own = NONE;

function read(): Own {
  let next: string | null = null;
  // A browser that keeps nothing: what was done stands until the page closes.
  try { next = localStorage.getItem(KEY); } catch { return own; }
  if (next === raw) return own;
  raw = next;
  try {
    const v: unknown = JSON.parse(next ?? '{}');
    own = v && typeof v === 'object' ? v as Own : NONE;
  } catch { own = NONE; }
  return own;
}

function write(change: Partial<Own>) {
  own = { ...read(), ...change };
  try { localStorage.setItem(KEY, raw = JSON.stringify(own)); } catch { /* for this page only */ }
  window.dispatchEvent(new Event(EVENT));
}

function subscribe(listener: () => void) {
  window.addEventListener(EVENT, listener);
  window.addEventListener('storage', listener);
  return () => { window.removeEventListener(EVENT, listener); window.removeEventListener('storage', listener); };
}

export const useOwn = () => useSyncExternalStore(subscribe, read, () => NONE);

/** This browser's id for reactions and votes, made when first asked for. */
export function deviceId(): string {
  const have = read().device;
  if (typeof have === 'string' && have.length >= 8 && have.length <= 64) return have;
  const device = Array.from(crypto.getRandomValues(new Uint8Array(16)), (b) => b.toString(16).padStart(2, '0')).join('');
  write({ device });
  return device;
}

function kept(map: Record<string, string> | undefined, key: string, value: string | null): Record<string, string> {
  const rest = Object.entries(map ?? {}).filter(([k]) => k !== key);
  return Object.fromEntries(value == null ? rest : [...rest, [key, value] as const].slice(-MOST));
}

export const keepReaction = (article: string, kind: string | null) => write({ react: kept(read().react, article, kind) });
export const keepVote = (poll: string, option: string) => write({ vote: kept(read().vote, poll, option) });
export const keepName = (name: string) => write({ name });
