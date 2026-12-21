/* Plays the story in "From first agent to last" (style.css, "Story", has the timeline).
   With reduced motion nothing loads and only the still shows. Otherwise, a second after the
   page has loaded and once the section's picture is in view, the four frames are fetched from
   this site, and when they are decoded the story starts from its beginning; it pauses while the
   picture is off-screen or the tab is hidden.
   For pictures, #story-at=6.5 holds the story at 6.5 seconds. */
(function () {
  var screen = document.querySelector('.story-screen');
  var story = screen && screen.querySelector('.story');
  if (!story || !('IntersectionObserver' in window) || !story.getAnimations) return;

  var reduce = window.matchMedia('(prefers-reduced-motion: reduce)');
  var started = false;
  var onScreen = false;
  var loaded = false;

  function setPaused() {
    screen.classList.toggle('paused', !onScreen || document.hidden);
  }

  function holdAt(seconds) {
    story.getAnimations({ subtree: true }).forEach(function (a) {
      a.currentTime = a.animationName === 'story-in' ? 1200 : seconds * 1000;
      a.pause();
    });
  }

  function start() {
    if (started || reduce.matches || !loaded || !onScreen) return;
    started = true;
    var frames = Array.prototype.slice.call(story.querySelectorAll('img[data-src]'));
    Promise.all(frames.map(function (img) {
      img.src = img.getAttribute('data-src');
      return img.decode();
    })).then(function () {
      if (reduce.matches) return;
      screen.classList.add('play');
      var at = /story-at=([\d.]+)/.exec(location.hash);
      if (at) holdAt(parseFloat(at[1]));
    }, function () { /* a frame failed: keep the still */ });
  }

  new IntersectionObserver(function (entries) {
    onScreen = entries[entries.length - 1].isIntersecting;
    setPaused();
    start();
  }).observe(screen);
  document.addEventListener('visibilitychange', setPaused);

  reduce.addEventListener('change', function () {
    if (reduce.matches) screen.classList.remove('play');
    else if (started) screen.classList.add('play');
    else start();
  });

  // A second after load, so the frames never compete with what the page needs first.
  function afterLoad() { setTimeout(function () { loaded = true; start(); }, 1000); }
  if (document.readyState === 'complete') afterLoad();
  else window.addEventListener('load', afterLoad);
})();
