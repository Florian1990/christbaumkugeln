// Starts the game in the browser: one window at a time, newest version first, then the engine.
// What the running game needs from the browser is in bridge.js.

const german = navigator.language.startsWith('de');
const status = document.getElementById('status');
const progress = status.querySelector('progress');

function notice(text, caption, action) {
  const [p, button] = [status.querySelector('p'), status.querySelector('button')];
  progress.hidden = true;
  p.hidden = button.hidden = false;
  p.textContent = text;
  button.textContent = caption;
  button.onclick = action;
  document.body.append(status);
}

function failed(error) {
  console.error(error);
  notice((german ? 'Das Spiel konnte nicht gestartet werden.' : 'The game could not be started.')
    + `\n${error?.message ?? error}`, german ? 'Neu laden' : 'Reload', () => location.reload());
}

/** Two windows would overwrite each other's saved game: the one opened last takes over. */
function takeOver() {
  if (!navigator.locks) return Promise.resolve();
  return new Promise((resolve) => {
    navigator.locks.request('christbaumkugeln', { steal: true }, () => {
      resolve();
      return new Promise(() => {});  // until this page is gone
    }).catch(() => location.replace('?paused'));  // leaves the page, which stops the engine at once
  });
}

/** A version downloaded earlier is waiting: switch to it now, before anything of the old one runs. */
async function update() {
  const waiting = (await navigator.serviceWorker?.getRegistration())?.waiting;
  if (!waiting) return;
  await new Promise((resolve) => {
    navigator.serviceWorker.addEventListener('controllerchange', () => location.reload());
    waiting.postMessage('activate');
    setTimeout(resolve, 5000);  // rather the old version than none
  });
}

/** Offline copy and updates. After the start, so that the first visit does not load everything twice. */
async function keepUpToDate() {
  if (!navigator.serviceWorker) return;
  const registration = await navigator.serviceWorker.register('sw.js', { updateViaCache: 'none' });
  document.addEventListener('visibilitychange', () => {
    if (!document.hidden) registration.update().catch(() => {});  // offline
  });
}

export async function start(config) {
  if (new URLSearchParams(location.search).has('paused')) {
    notice(german ? 'Das Spiel wurde in einem anderen Fenster geöffnet.' : 'The game was opened in another window.',
      german ? 'Hier weiterspielen' : 'Continue here', () => location.replace('./'));
    return;
  }
  try {
    await import('./bridge.js');  // without it the game could not check a PIN
    await takeOver();
    await update();
    const missing = Engine.getMissingFeatures({ threads: false });
    if (missing.length) throw new Error(missing.join('\n'));
    const engine = new Engine(config);
    await engine.preloadFile('twemoji.woff2', '/tmp/twemoji.woff2').catch(console.warn);  // see ui.gd
    await engine.startGame({
      onProgress(current, total) {
        if (total > 0) [progress.value, progress.max] = [current, total];
      },
    });
    Christbaum.tameKeyboard(document.getElementById('canvas'));
    status.remove();
    navigator.storage?.persist?.().catch(() => {});
  } catch (error) {
    failed(error);
  }
  // Also after a failure: the next version may work.
  keepUpToDate().catch(console.warn);
}
