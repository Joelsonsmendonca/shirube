const String storyCss = r'''
:root {
  --bg: #050608;
  --sheet: #0d1016;
  --raised: #141923;
  --ink: #f3efe6;
  --muted: #98a0ad;
  --hairline: #1e2430;
  --hairline-strong: #2c3546;
  --indigo: #5b8def;
  --indigo-soft: rgba(91, 141, 239, 0.14);
  --hanko: #c83e37;
  --gold: #d4a853;
  --serif: "Shippori Mincho", "Noto Serif JP", "Yu Mincho", serif;
}
* { box-sizing: border-box; }
body {
  margin: 0;
  background: radial-gradient(720px 380px at 80% -60px, rgba(91, 141, 239, 0.08), transparent 70%), var(--bg);
  color: var(--ink);
  font-family: "Inter", -apple-system, BlinkMacSystemFont, "Segoe UI", sans-serif;
  line-height: 1.6;
  -webkit-font-smoothing: antialiased;
}
a { color: var(--indigo); }
a:focus-visible, button:focus-visible { outline: 2px solid var(--indigo); outline-offset: 2px; }
.js-only { display: none; }
.js .js-only { display: flex; }
.js .furi.js-only { display: inline-flex; }

.bar {
  position: sticky; top: 0; z-index: 20;
  display: flex; align-items: center; justify-content: space-between; gap: 12px;
  padding: 10px clamp(16px, 4vw, 32px);
  background: rgba(5, 6, 8, 0.88);
  backdrop-filter: blur(12px);
  border-bottom: 1px solid var(--hairline);
}
.brand { display: inline-flex; align-items: center; gap: 10px; color: var(--ink); text-decoration: none; font-weight: 600; }
.brand img { border-radius: 6px; }
.tools { display: flex; align-items: center; gap: 12px; flex-wrap: wrap; justify-content: flex-end; }
.langs { display: flex; gap: 4px; }
.langs a {
  padding: 6px 10px; border-radius: 999px; font-size: 0.85rem;
  color: var(--muted); text-decoration: none;
}
.langs a[aria-current="page"] { color: var(--ink); background: var(--raised); }
button { font: inherit; }
.furi, .play, .tr-toggle, .btn, .sheet-tools button {
  align-items: center; gap: 6px;
  min-height: 40px; padding: 8px 14px;
  border-radius: 999px; border: 1px solid var(--hairline-strong);
  background: var(--sheet); color: var(--ink); cursor: pointer; font-size: 0.9rem;
}
.furi[aria-pressed="true"] { border-color: var(--indigo); background: var(--indigo-soft); }
.play[aria-busy="true"] { border-color: var(--gold); color: var(--gold); }
.play:disabled { opacity: 0.4; cursor: not-allowed; }

.story { max-width: 46rem; margin: 0 auto; padding: 32px clamp(16px, 4vw, 32px) 64px; }
.story-head h1 { font-family: var(--serif); font-size: clamp(2rem, 6vw, 2.8rem); margin: 4px 0 8px; line-height: 1.2; }
.meta { color: var(--gold); font-size: 0.85rem; letter-spacing: 0.04em; margin: 0; }
.summary { color: var(--muted); margin: 0 0 24px; font-size: 1.05rem; }
.hint { color: var(--muted); font-size: 0.9rem; margin: 24px 0 8px; }
h2 { font-size: 1.05rem; letter-spacing: 0.02em; margin: 40px 0 12px; }

.before ul { list-style: none; padding: 0; margin: 0; display: flex; flex-wrap: wrap; gap: 8px; }
.before li {
  display: flex; align-items: baseline; gap: 8px;
  padding: 8px 14px; border-radius: 12px;
  background: var(--sheet); border: 1px solid var(--hairline);
}
.before .jp { font-family: var(--serif); font-size: 1.3rem; }
.kana { color: var(--muted); font-size: 0.85rem; }
.mean { font-size: 0.9rem; }

.scene { margin: 28px 0 0; padding-top: 28px; border-top: 1px solid var(--hairline); }
.scene:first-of-type { border-top: 0; padding-top: 0; }
figure { margin: 0 0 20px; }
figure img { display: block; width: 100%; height: auto; border-radius: 14px; background: var(--sheet); }

.line { margin: 0 0 22px; }
.line p.jp {
  font-family: var(--serif);
  font-size: clamp(1.45rem, 4.6vw, 1.9rem);
  line-height: 2.3;
  margin: 0;
  overflow-wrap: anywhere;
}
/* A word never splits from its ruby at a line break. */
button.w {
  all: unset;
  white-space: nowrap;
  cursor: pointer;
  border-radius: 6px;
  padding: 0 1px;
  transition: background 120ms ease;
}
button.w:hover, button.w[aria-expanded="true"] { background: var(--indigo-soft); }
button.w:focus-visible { outline: 2px solid var(--indigo); outline-offset: 1px; }
rt { font-size: 0.48em; color: var(--muted); font-family: var(--serif); }
/* Hiding furigana keeps its height so the sentence never jumps. */
.no-furi rt { visibility: hidden; }
.line-tools { gap: 8px; margin: 6px 0 0; flex-wrap: wrap; }
.tr { color: var(--muted); margin: 8px 0 0; font-size: 1rem; }
.js .tr { display: none; }
.js .line.open .tr { display: block; }

.glossary dl { display: grid; grid-template-columns: repeat(auto-fill, minmax(13rem, 1fr)); gap: 8px; margin: 0; }
.glossary dl div { padding: 10px 14px; border-radius: 12px; background: var(--sheet); border: 1px solid var(--hairline); }
.glossary dt { font-family: var(--serif); font-size: 1.25rem; display: flex; flex-direction: column; }
.glossary dt .kana { font-family: "Inter", sans-serif; }
.glossary dd { margin: 4px 0 0; font-size: 0.92rem; }

.notes article { padding: 14px 16px; border-left: 2px solid var(--hanko); background: var(--sheet); border-radius: 0 12px 12px 0; margin: 0 0 12px; }
.notes h3 { margin: 0 0 6px; font-size: 1rem; }
.notes p { margin: 0; }
.notes .source { margin-top: 8px; font-size: 0.85rem; }

.cta {
  margin: 48px 0 0; padding: 24px; border-radius: 18px;
  background: linear-gradient(160deg, var(--raised), var(--sheet));
  border: 1px solid var(--hairline-strong);
}
.cta h2 { margin: 0 0 8px; font-family: var(--serif); font-size: 1.4rem; }
.cta p { color: var(--muted); margin: 0 0 18px; }
.btn { display: inline-flex; text-decoration: none; background: var(--ink); color: var(--bg); border-color: var(--ink); font-weight: 600; }

.more ul { list-style: none; padding: 0; margin: 0; display: grid; gap: 8px; }
.more a { display: flex; flex-direction: column; padding: 12px 16px; border-radius: 12px; background: var(--sheet); border: 1px solid var(--hairline); color: var(--ink); text-decoration: none; }
.more a:hover { border-color: var(--hairline-strong); }
.more span { color: var(--muted); font-size: 0.9rem; }

.foot { max-width: 46rem; margin: 0 auto; padding: 0 clamp(16px, 4vw, 32px) 120px; color: var(--muted); font-size: 0.82rem; }
.foot a { color: var(--muted); }

.sheet {
  position: fixed; left: 50%; bottom: 16px; transform: translateX(-50%);
  width: min(30rem, calc(100% - 24px)); z-index: 30;
  padding: 18px 20px; border-radius: 18px;
  background: var(--raised); border: 1px solid var(--hairline-strong);
  box-shadow: 0 18px 48px rgba(0, 0, 0, 0.55);
}
.sheet[hidden] { display: none; }
.sheet p { margin: 0; }
.sheet-word { font-family: var(--serif); font-size: 2rem; line-height: 1.3; }
.sheet-read { color: var(--muted); }
.sheet-mean { margin-top: 6px !important; font-size: 1.05rem; }
.sheet-tools { display: flex; gap: 8px; margin-top: 14px; }
.sheet-tools button { display: inline-flex; }
.sheet-tools button[hidden] { display: none; }

.langs .short { display: none; }
@media (max-width: 480px) {
  .brand span, .langs .long { display: none; }
  .langs .short { display: inline; }
  .langs a { padding: 6px 8px; }
}
@media (prefers-reduced-motion: reduce) { button.w { transition: none; } }
''';

const String storyJs = r'''
(function () {
  'use strict';
  var root = document.documentElement;
  try { localStorage.setItem('shirube_site_lang', root.dataset.siteLang); } catch (_) {}

  var player = new Audio();
  var playing = null;
  function stop() {
    player.pause();
    if (playing) playing.removeAttribute('aria-busy');
    playing = null;
  }
  function play(button, src) {
    stop();
    playing = button;
    button.setAttribute('aria-busy', 'true');
    player.src = src;
    player.play().catch(function (err) {
      // A missing or undecodable clip disables only that button.
      console.warn('story audio failed', src, err);
      button.disabled = true;
      stop();
    });
  }
  player.addEventListener('ended', stop);
  player.addEventListener('error', function () {
    if (playing) {
      console.warn('story audio failed', player.src);
      playing.disabled = true;
    }
    stop();
  });
  document.addEventListener('visibilitychange', function () {
    if (document.hidden) stop();
  });

  var furi = document.querySelector('.furi');
  if (furi) {
    furi.addEventListener('click', function () {
      var on = furi.getAttribute('aria-pressed') !== 'true';
      furi.setAttribute('aria-pressed', on ? 'true' : 'false');
      document.body.classList.toggle('no-furi', !on);
    });
  }

  var sheet = document.getElementById('gloss');
  var sheetPlay = sheet.querySelector('.sheet-play');
  var current = null;
  function closeSheet() {
    sheet.hidden = true;
    if (current) {
      current.setAttribute('aria-expanded', 'false');
      current.focus();
    }
    current = null;
  }
  function openSheet(word) {
    if (current) current.setAttribute('aria-expanded', 'false');
    current = word;
    word.setAttribute('aria-expanded', 'true');
    sheet.querySelector('.sheet-word').textContent = word.dataset.word;
    sheet.querySelector('.sheet-read').textContent = word.dataset.read;
    sheet.querySelector('.sheet-mean').textContent = word.dataset.mean;
    sheetPlay.hidden = !word.dataset.audio;
    sheetPlay.disabled = false;
    sheet.hidden = false;
  }
  document.querySelectorAll('button.w').forEach(function (word) {
    word.setAttribute('aria-expanded', 'false');
    word.setAttribute('aria-controls', 'gloss');
    word.addEventListener('click', function () {
      if (current === word) { closeSheet(); return; }
      openSheet(word);
    });
  });
  sheetPlay.addEventListener('click', function () {
    if (current && current.dataset.audio) play(sheetPlay, current.dataset.audio);
  });
  sheet.querySelector('.sheet-close').addEventListener('click', closeSheet);
  document.addEventListener('keydown', function (e) {
    if (e.key === 'Escape' && !sheet.hidden) closeSheet();
  });

  document.querySelectorAll('.play').forEach(function (button) {
    button.addEventListener('click', function () {
      if (playing === button) { stop(); return; }
      play(button, button.dataset.audio);
    });
  });
  document.querySelectorAll('.tr-toggle').forEach(function (button) {
    button.addEventListener('click', function () {
      var line = button.closest('.line');
      var open = line.classList.toggle('open');
      button.setAttribute('aria-expanded', open ? 'true' : 'false');
      button.textContent = open ? button.dataset.hide : button.dataset.show;
    });
  });
})();
''';
