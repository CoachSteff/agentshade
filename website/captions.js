/* Captions on by default for every <video> with a <track default>.
   Chrome and Firefox honour the default attribute; Safari leaves it off under its Automatic caption
   setting, and re-picks tracks each time it finds the ones inside the MP4 (on load and on first playback).
   So switch the default track on, and any other showing track off, at load and on every one of those
   media events until playback first starts. After that the visitor's choice in the captions menu stands. */
(function () {
  'use strict';
  document.querySelectorAll('video').forEach(function (video) {
    var el = video.querySelector('track[default]');
    if (!el || !el.track) return;
    var done = false;
    function on() {
      if (done) return;
      for (var i = 0; i < video.textTracks.length; i++) {
        var t = video.textTracks[i];
        if (t !== el.track && t.mode === 'showing') t.mode = 'disabled';
      }
      el.track.mode = 'showing';
    }
    on();
    ['loadedmetadata', 'loadeddata', 'canplay'].forEach(function (e) { video.addEventListener(e, on); });
    video.textTracks.addEventListener('addtrack', function () { setTimeout(on, 0); });
    video.addEventListener('playing', function () { on(); setTimeout(function () { on(); done = true; }, 250); }, { once: true });
  });
})();
