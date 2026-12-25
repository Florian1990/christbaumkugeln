// Keeps the sound of the game awake. Browsers allow sound only after the first tap. Safari on
// iPhone and iPad also interrupts it when the app was in the background, and may then call it
// "running" although it stands still. Godot only reacts to taps while it is "suspended".
// Loaded before the engine, because it has to see the AudioContext being made.

const Original = window.AudioContext ?? window.webkitAudioContext;
let context = null;
let allowed = false;  // was running once, so it may be woken without a tap
let last = -1;  // position at the last look

function wake() {
  if (!context || context.state === 'closed') return;
  if (document.hidden) context.suspend().catch(() => {});
  else if (context.state !== 'running') context.resume().catch(() => {});
}

/** Every now and then: does it really play? */
function look() {
  if (!context || document.hidden) {
    last = -1;
    return;
  }
  if (context.state === 'running') {
    allowed = true;
    if (context.currentTime === last) context.suspend().then(wake, () => {});
    last = context.currentTime;
  } else {
    last = -1;
    if (allowed) wake();
  }
}

if (Original) {
  window.AudioContext = class extends Original {
    constructor(...options) {
      super(...options);
      context = this;
    }
  };
  for (const type of ['touchend', 'pointerup', 'click', 'keydown']) window.addEventListener(type, wake, true);
  document.addEventListener('visibilitychange', wake);  // also silences the game in the background
  window.addEventListener('pageshow', wake);
  setInterval(look, 1000);
}
