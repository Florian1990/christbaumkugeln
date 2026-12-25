// Makes the on-screen keyboard and the text fields of the game get along. For the keyboard Godot
// moves the focus from the canvas to a hidden <input> or <textarea>, with two side effects:
// - The game believes its window is inactive and draws no caret.
// - Every tap takes the focus away from the hidden field and gives it back. Safari on iPhone and
//   iPad closes the keyboard over that, although the player only tapped the same field again.

/** Height of the keyboard as part of the window. */
export function keyboardHeight() {
  const hidden = 1 - (window.visualViewport?.height ?? innerHeight) / innerHeight;
  return hidden > 0.15 ? hidden : 0;  // less is only a bar of the browser
}

/** To be called once the engine runs and has made its hidden fields. */
export function tameKeyboard(canvas) {
  const fields = [...canvas.parentNode.querySelectorAll(':scope > input, :scope > textarea')];
  const { focus, blur } = HTMLElement.prototype;
  // Without a visible keyboard a field may have the focus, too: Safari opens the keyboard only
  // if the field gets the focus anew during a tap. So then everything has to stay as it is.
  const typing = () => fields.includes(document.activeElement) && keyboardHeight() > 0;
  let moving = false;
  let leaving = null;

  window.addEventListener('blur', (event) => {
    if (moving && event.target === canvas) event.stopImmediatePropagation();
  }, true);

  canvas.focus = (...options) => {
    if (!typing()) focus.apply(canvas, options);
  };
  for (const field of fields) {
    field.blur = () => {
      if (document.activeElement !== field) return;  // Godot always calls it for all fields
      if (!typing()) {
        blur.call(field);
        return;
      }
      // Often the focus comes back right away, for the same text or the next one.
      leaving = field;
      queueMicrotask(() => {
        if (leaving === field) blur.call(field);
        leaving = null;
      });
    };
    field.focus = (...options) => {
      leaving = null;
      if (typing() && document.activeElement === field) return;
      moving = true;
      focus.apply(field, options);
      moving = false;
    };
  }
}
