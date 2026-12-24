import { initializeApp } from 'firebase/app';
import {
  getAuth, connectAuthEmulator, isSignInWithEmailLink, signInWithEmailLink,
} from 'firebase/auth';

const config = window.HH_FIREBASE_CONFIG;
const form = document.getElementById('form');
const email = document.getElementById('email');
const submit = document.getElementById('submit');
const message = document.getElementById('message');

function show(text) { message.textContent = text; }

function explain(error) {
  const code = String((error && error.code) || '');
  if (code === 'auth/invalid-action-code' || code === 'auth/expired-action-code') {
    return 'This sign-in link is invalid or has expired. Return to the game and request a new link.';
  }
  if (code === 'auth/invalid-email' || code === 'auth/user-disabled') {
    return 'Check that this is the email address that received the link.';
  }
  if (code === 'auth/quota-exceeded') return 'Sign-in email limit reached. Try again tomorrow.';
  return 'Could not sign in. Check your connection and try again.';
}

if (!config) {
  submit.disabled = true;
  show('Cloud saves are not configured for this build.');
} else {
  const app = initializeApp(config);
  const auth = getAuth(app);
  if (config.emulator) connectAuthEmulator(auth, config.emulator.authUrl, { disableWarnings: true });
  const href = window.location.href;
  // Keep the one-time code out of the address bar and history before waiting for input.
  window.history.replaceState(null, '', '/play/callback.html');
  if (!isSignInWithEmailLink(auth, href)) {
    submit.disabled = true;
    show('This sign-in link is invalid or has expired. Return to the game and request a new link.');
  } else {
    form.addEventListener('submit', async (event) => {
      event.preventDefault();
      const address = email.value.trim();
      if (!address) { show('Enter the email address that received the link.'); email.focus(); return; }
      submit.disabled = true;
      show('Signing in…');
      try {
        await signInWithEmailLink(auth, address, href);
        window.history.replaceState(null, '', '/play/');
        window.location.replace('/play/');
      } catch (error) {
        submit.disabled = false;
        show(explain(error));
      }
    });
  }
}
