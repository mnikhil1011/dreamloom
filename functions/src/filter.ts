/**
 * Checks words players write for others to read (names now; clan names and
 * chat use the same rules). More words can be added without a release in
 * the Firestore document config/filter ({ words: [...] }).
 */

/** Refused as a whole word, also when spelled with symbols or repeats. */
const WORDS = [
  'anal', 'anus', 'arse', 'ass', 'cock', 'coon', 'cum', 'dick', 'dyke', 'fag', 'gand', 'gaand',
  'hitler', 'isis', 'jizz', 'kike', 'kkk', 'lund', 'lauda', 'loda', 'mc', 'bc', 'bkl', 'nazi',
  'nude', 'nudes', 'penis', 'rand', 'rape', 'sex', 'sexy', 'spic', 'tit', 'tits', 'chod', 'chut',
  'porn', 'randi', 'laude', 'lavde', 'shit', 'shitty', 'bullshit',
  'kutta', 'kutti', 'kamina', 'harami', 'saala', 'suar',
  'चूत', 'लंड', 'गांड', 'रंडी', 'कुत्ता', 'हरामी', 'भोसड़ी',
];

/**
 * Refused anywhere inside a word. Only what no real name holds: "shit" is
 * in Harshit and Akshita, "porn" in Pornima, "laude" in Claude, so those
 * are whole words above.
 */
const PARTS = [
  'asshole', 'bastard', 'bitch', 'blowjob', 'faggot', 'fuck', 'nigger', 'nigga', 'pussy',
  'rapist', 'retard', 'slut', 'vagina', 'whore', 'killyourself',
  'behenchod', 'bhenchod', 'bhosdi', 'bhosadi', 'chutiya', 'chutiye', 'gandu', 'madarchod',
  'jhant', 'मादरचोद', 'बहनचोद', 'भेनचोद', 'चूतिया', 'गांडू',
];

const LOOKS: Record<string, string> = {
  '0': 'o', '1': 'i', '3': 'e', '4': 'a', '5': 's', '7': 't', '8': 'b', '@': 'a', $: 's', '!': 'i', '|': 'i',
};

/** Lower case, accents and look-alike signs turned into plain letters. */
function plain(text: string): string {
  return text
    .normalize('NFKD')
    .toLowerCase()
    .replace(/[\u0300-\u036f\u200b-\u200f\u2060\ufeff]/g, '')
    .split(/(\s+)/)
    // Plain numbers stay numbers: 455 is not a word.
    .map((w) => (/\p{L}/u.test(w) ? [...w].map((c) => LOOKS[c] ?? c).join('') : w))
    .join('');
}

/** Each run of one letter becomes a single one: "fuuuck" is "fuck". */
const single = (s: string): string => s.replace(/(.)\1+/gu, '$1');

const SPLIT = /[^\p{L}\p{M}]+/u;

export function hasBadWord(text: string, more: readonly string[] = []): boolean {
  const p = plain(text);
  const tokens = p.split(SPLIT).filter(Boolean);
  const exact = new Set([...WORDS, ...more].map(plain));
  for (const t of tokens) if (exact.has(t)) return true;
  // A stretched word only counts when it is really stretched, so that
  // "class" or "Bass" never turn into something else.
  for (const t of tokens) {
    if (/(.)\1\1/u.test(t) && (exact.has(single(t)) || exact.has(t.replace(/(.)\1+/gu, '$1$1')))) return true;
  }
  // Letters spelled out one by one: "f u c k", "s.e.x".
  const spelled = tokens.join(' ').match(/(?:^| )\p{L}(?: \p{L}){2,}(?= |$)/gu) ?? [];
  for (const run of spelled) if (exact.has(run.replace(/ /g, ''))) return true;
  // The strong ones, also inside a word. Whole sentences are not glued
  // together ("push it" is fine).
  const pieces = [...tokens, ...spelled.map((r) => r.replace(/ /g, ''))];
  const parts = PARTS.map(plain);
  return pieces.some((t) => {
    const s = /(.)\1\1/u.test(t) ? single(t) : null;
    return parts.some((w) => t.includes(w) || (s?.includes(single(w)) ?? false));
  });
}

/** Links, addresses, phone numbers and handles: ways to leave the game. */
export function hasContact(text: string): boolean {
  const t = text.normalize('NFKC').toLowerCase();
  if (/https?:|www\.|\b[a-z0-9-]+(\.|\s?[([]dot[)\]]\s?)(com|net|org|in|io|gg|me|co|xyz|ly|app|link|info|ru|tk|site|online|shop)\b/.test(t)) return true;
  if (/[^\s@]@[^\s@]/.test(t) || /(^|\s)@\w{2,}/.test(t)) return true;
  if (/\b(whats\s?app|telegram|insta(gram)?|snap\s?chat|discord|tiktok)\b/.test(t)) return true;
  // Seven or more digits, also with spaces or dashes between them.
  return /\p{Nd}(?:[\s().+-]*\p{Nd}){6,}/u.test(t);
}

export function isClean(text: string, more: readonly string[] = []): boolean {
  return !hasBadWord(text, more) && !hasContact(text);
}

export const NAME_MIN = 3;
export const NAME_MAX = 20;

export type NameProblem = 'too-short' | 'too-long' | 'letters' | 'not-allowed';

/** A player or clan name, tidied; or why it can't be used. */
export function checkName(raw: unknown, more: readonly string[] = []):
  { ok: true; name: string } | { ok: false; reason: NameProblem } {
  if (typeof raw !== 'string' || raw.length > 200) return { ok: false, reason: 'letters' };
  const name = raw.normalize('NFC').trim().replace(/\s+/g, ' ');
  const length = [...name].length;
  if (length < NAME_MIN) return { ok: false, reason: 'too-short' };
  if (length > NAME_MAX) return { ok: false, reason: 'too-long' };
  if (!/^[\p{L}\p{M}\p{Nd} '._-]+$/u.test(name) || !/\p{L}/u.test(name)) return { ok: false, reason: 'letters' };
  // Only the game speaks as the game.
  if (/\b(luma|admin|moderator|dreamloom|official|support)\b/i.test(name)) return { ok: false, reason: 'not-allowed' };
  if (!isClean(name, more)) return { ok: false, reason: 'not-allowed' };
  return { ok: true, name };
}

const FIRST = [
  'Sleepy', 'Dreamy', 'Cosy', 'Drowsy', 'Gentle', 'Starry', 'Moonlit', 'Misty', 'Quiet', 'Velvet',
  'Silver', 'Floating', 'Humming', 'Snoozy', 'Twilight', 'Feather',
];
const SECOND = [
  'Otter', 'Owl', 'Whale', 'Fox', 'Lantern', 'Pillow', 'Cloud', 'Comet', 'Moth', 'Panda', 'Koala',
  'Heron', 'Turtle', 'Rabbit', 'Star', 'Badger',
];

/** A name to start with, such as "Sleepy Otter 214". */
export function dreamName(random: () => number): string {
  const pick = (l: string[]): string => l[Math.floor(random() * l.length)];
  return `${pick(FIRST)} ${pick(SECOND)} ${100 + Math.floor(random() * 900)}`;
}
