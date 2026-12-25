// What the game needs from the browser, called by scripts/web.gd as window.Christbaum.
import { hash, verify } from './argon2.js';

const ios = /iPhone|iPad|iPod/.test(navigator.userAgent)
  || (navigator.userAgent.includes('Macintosh') && navigator.maxTouchPoints > 1);
const installed = matchMedia('(display-mode: standalone), (display-mode: fullscreen)').matches || navigator.standalone === true;
const touch = matchMedia('(pointer: coarse)').matches;
const HINT_SEEN = 'christbaumkugeln-install-hint';
let installPrompt = null;
let leaving = false;

window.addEventListener('beforeinstallprompt', (event) => {
  event.preventDefault();
  installPrompt = event;
});
// iOS moves the page to show the text field; the game makes room for the keyboard itself.
window.visualViewport?.addEventListener('scroll', () => window.scrollTo(0, 0));

function download(file) {
  const link = document.createElement('a');
  link.href = URL.createObjectURL(file);
  link.download = file.name;
  link.click();
  setTimeout(() => URL.revokeObjectURL(link.href), 60000);
}

window.Christbaum = {
  hash,
  verify,

  /** Has to run inside of a tap. done(name, text) */
  chooseFile(done) {
    const input = document.createElement('input');
    input.type = 'file';
    // Android often does not know that .json is JSON, for example in files from messengers.
    input.accept = '.json,application/json,text/plain,application/octet-stream';
    input.hidden = true;
    input.onchange = async () => {
      const file = input.files[0];
      input.remove();
      if (file) done(file.name, await file.text().catch(() => ''));
    };
    input.oncancel = () => input.remove();
    document.body.append(input);
    input.click();
  },

  /** Has to run inside of a tap. done(true) once the file was passed on, done(false) if the player changed their mind. */
  saveFile(name, text, done) {
    const file = new File([text], name, { type: 'application/json' });
    // An installed web app on iOS cannot download, but share: to "Files" or right to a person.
    if (ios && navigator.canShare?.({ files: [file] })) {
      navigator.share({ files: [file] }).then(() => done(true), (error) => {
        if (error.name !== 'AbortError') download(file);
        done(error.name !== 'AbortError');
      });
    } else {
      download(file);
      done(true);
    }
  },

  small() {
    return Math.min(screen.width, screen.height) < 600;
  },

  /** Part of the window height hidden by the on-screen keyboard. */
  keyboard() {
    const hidden = 1 - (window.visualViewport?.height ?? innerHeight) / innerHeight;
    return hidden > 0.15 ? hidden : 0;  // less is only a bar of the browser
  },

  /** Space for notches and round corners as part of the window: "left,top,right,bottom" */
  insets() {
    const style = getComputedStyle(document.getElementById('insets'));
    return [parseFloat(style.paddingLeft) / innerWidth, parseFloat(style.paddingTop) / innerHeight,
      parseFloat(style.paddingRight) / innerWidth, parseFloat(style.paddingBottom) / innerHeight].join();
  },

  /** "" = nothing to do, "ios" or "menu" = needs instructions, "prompt" = install() works */
  installable() {
    if (installed) return '';
    return installPrompt ? 'prompt' : ios ? 'ios' : touch ? 'menu' : '';
  },
  install() {
    installPrompt?.prompt();
    installPrompt = null;
  },
  /** True once per device. */
  installHint() {
    try {
      if (!touch || localStorage.getItem(HINT_SEEN)) return false;
      localStorage.setItem(HINT_SEEN, '1');
      return true;
    } catch {
      return false;  // storage is switched off
    }
  },

  onHidden(done) {
    document.addEventListener('visibilitychange', () => done(document.hidden));
  },

  /** Back button of Android: done() closes a dialog, or calls leave() if none is open. */
  onBack(done) {
    if (!touch) return;
    history.pushState(null, '');
    window.addEventListener('popstate', () => {
      if (leaving) return;
      done();
      if (leaving) history.back();
      else history.pushState(null, '');
    });
  },
  leave() {
    leaving = true;
  },

  reload() {
    location.reload();
  },
};
