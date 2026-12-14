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
