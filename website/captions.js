/* Captions on by default for every <video> with a <track default>.
   Chrome and Firefox honour the default attribute; Safari leaves it off under its Automatic caption
   setting. So switch that track on when the page loads, and once more when playback first starts
   (Safari re-picks tracks when it finds the ones inside the MP4). After that the visitor's choice in
   the player's captions menu stands. */
(function () {
  'use strict';
  document.querySelectorAll('video').forEach(function (video) {
    var el = video.querySelector('track[default]');
    if (!el || !el.track) return;
    function on() {
      for (var i = 0; i < video.textTracks.length; i++) {
        var t = video.textTracks[i];
        if (t !== el.track && t.mode === 'showing') t.mode = 'disabled';
      }
      el.track.mode = 'showing';
    }
    on();
    video.addEventListener('playing', on, { once: true });
  });
})();
