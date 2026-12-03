import { Timestamp } from 'firebase/firestore';

// Mirrors functions/index.js `buildJournalEntryId`: sha256(`${uid}_${YYYYMMDD_KST}`)
// truncated to 32 hex chars.

function todayKstDateParts(): { year: number; month: number; day: number } {
  const now = new Date();
  const kst = new Date(now.getTime() + 9 * 60 * 60 * 1000);
  return {
    year: kst.getUTCFullYear(),
    month: kst.getUTCMonth(),
    day: kst.getUTCDate(),
  };
}

export function isKstToday(value: unknown): boolean {
  if (!(value instanceof Timestamp)) return false;
  const d = value.toDate();
  const kst = new Date(d.getTime() + 9 * 60 * 60 * 1000);
  const today = todayKstDateParts();
  return (
    kst.getUTCFullYear() === today.year &&
    kst.getUTCMonth() === today.month &&
    kst.getUTCDate() === today.day
  );
}

export async function buildAiTodayEntryId(uid: string): Promise<string> {
  const { year, month, day } = todayKstDateParts();
  const seed = `${uid}_${String(year).padStart(4, '0')}${String(month + 1).padStart(2, '0')}${String(day).padStart(2, '0')}`;
  const bytes = new TextEncoder().encode(seed);
  const hash = await crypto.subtle.digest('SHA-256', bytes);
  return Array.from(new Uint8Array(hash))
    .map((b) => b.toString(16).padStart(2, '0'))
    .join('')
    .substring(0, 32);
}
