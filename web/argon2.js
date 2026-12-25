// Argon2id for the browser with the interface of addons/argon2. Synchronous, like there.
import { argon2id } from './noble/argon2.js';

const utf8 = (text) => new TextEncoder().encode(text);
const encode = (bytes) => btoa(String.fromCharCode(...bytes)).replace(/=+$/, '');
const decode = (text) => Uint8Array.from(atob(text), (c) => c.charCodeAt(0));

/** Returns the usual "$argon2id$v=19$..." text. The characters of salt are the salt, like there. */
export function hash(password, salt, memory, passes) {
  const bytes = utf8(salt);
  const result = argon2id(utf8(password), bytes, { t: passes, m: memory, p: 1, dkLen: 32 });
  return `$argon2id$v=19$m=${memory},t=${passes},p=1$${encode(bytes)}$${encode(result)}`;
}

export function verify(password, encoded) {
  const found = /^\$argon2id\$v=19\$m=(\d+),t=(\d+),p=1\$([^$]+)\$([^$]+)$/.exec(encoded);
  if (!found) return false;
  try {
    const expected = decode(found[4]);
    const result = argon2id(utf8(password), decode(found[3]),
      { t: Number(found[2]), m: Number(found[1]), p: 1, dkLen: expected.length });
    return result.reduce((difference, byte, i) => difference | (byte ^ expected[i]), 0) === 0;
  } catch (error) {
    console.error(error);
    return false;
  }
}
