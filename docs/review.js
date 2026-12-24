// The owner's review page. The server decides who may use it (the
// addresses in Firestore's config/admins); this page holds no keys.
const SDK = 'https://www.gstatic.com/firebasejs/12.6.0/';
const $ = (id) => document.getElementById(id);
const show = (id, on) => { $(id).hidden = !on; };
const say = (text) => { $('status').textContent = text; };
const WHY = {
  rude: 'rude or hateful', sexual: 'sexual', threat: 'a threat or danger', spam: 'spam', private: 'private details', other: 'something else',
};

/** The console shows JavaScript, not JSON: both are understood. */
export function readConfig(text) {
  const out = {};
  for (const m of text.matchAll(/["']?(\w+)["']?\s*:\s*["']([^"']+)["']/g)) out[m[1]] = m[2];
  return out.apiKey && out.projectId && out.appId ? out : null;
}

function line(tag, className, text) {
  const e = document.createElement(tag);
  if (className) e.className = className;
  // Always as text: what players write never becomes part of the page.
  e.textContent = text;
  return e;
}

function card(r, act) {
  const box = line('article', 'report', '');
  const days = Math.floor((Date.now() - r.at) / 864e5);
  box.append(
    line('p', 'small', `${r.what} · ${r.count} report${r.count === 1 ? '' : 's'}: ${r.why.map((w) => WHY[w] ?? w).join(', ')} · `
      + (days < 1 ? 'today' : `${days} days ago`)),
    line('p', 'said', r.what === 'message' ? r.text : r.name),
  );
  if (r.what === 'message') box.append(line('p', 'small', `by ${r.name}`));
  if (r.what === 'clan' && r.text) box.append(line('p', 'small', r.text));
  for (const m of r.around ?? []) box.append(line('p', 'small', `${m.name}: ${m.text}`));
  box.append(line('p', 'small', `Strikes in 90 days: ${r.strikes.length}${r.muted ? ' (muted now)' : ''}`));
  const buttons = [['dismiss', 'Nothing wrong'], ['remove', r.what === 'message' ? 'Remove, next strike' : 'Replace the name']];
  if (r.what !== 'clan') buttons.push(['ban', 'Ban from typing']);
  for (const [what, words] of buttons) {
    const b = line('button', what === 'ban' ? 'stop' : '', words);
    b.onclick = async () => {
      if (what === 'ban' && !confirm(`Ban ${r.name} from typing for good?`)) return;
      for (const x of box.querySelectorAll('button')) x.disabled = true;
      if (await act(r.id, what)) box.remove();
      else for (const x of box.querySelectorAll('button')) x.disabled = false;
    };
    box.append(b);
  }
  return box;
}

async function start() {
  const config = readConfig(localStorage.getItem('dreamloom-review') ?? '');
  show('setup', !config);
  $('save').onclick = () => {
    if (!readConfig($('config').value)) return say('That does not look like the web app settings.');
    localStorage.setItem('dreamloom-review', $('config').value);
    location.reload();
  };
  if (!config) return;
  const [{ initializeApp }, auth, fn] = await Promise.all(
    ['firebase-app.js', 'firebase-auth.js', 'firebase-functions.js'].map((f) => import(SDK + f)),
  );
  const app = initializeApp(config);
  const user = auth.getAuth(app);
  const moderate = fn.httpsCallable(fn.getFunctions(app, 'us-central1'), 'moderate');

  const act = async (id, what) => {
    try {
      const ok = (await moderate({ do: 'act', id, what })).data.result.ok;
      say(ok ? 'Done.' : 'That did not work. Look again.');
      return ok;
    } catch (e) {
      say(`No answer: ${e.message}`);
      return false;
    }
  };
  const load = async () => {
    say('Looking…');
    try {
      const { result } = (await moderate({ do: 'queue' })).data;
      $('queue').replaceChildren(...result.map((r) => card(r, act)));
      say(result.length ? `${result.length} to review` : 'Nothing to review.');
    } catch (e) {
      $('queue').replaceChildren();
      say(e.code === 'functions/permission-denied' ? 'This Google account may not review.' : `No answer: ${e.message}`);
    }
  };
  $('reload').onclick = load;
  $('signin').onclick = () => auth.signInWithPopup(user, new auth.GoogleAuthProvider()).catch((e) => say(e.message));
  auth.onAuthStateChanged(user, (who) => {
    show('login', !who);
    show('reload', Boolean(who));
    if (who) load();
    else say('Sign in to see the reports.');
  });
}

start().catch((e) => say(e.message));
