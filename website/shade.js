/* The top picture, live: Agentshade's Deep Space map turning as it does on a Mac.
   A port of SceneRenderer.draw (Sources/Scene.swift) for the app's sample agents, default look
   (Sources/Settings.swift:147-151: rotation 1, glow 1, particles 1, grain 0.35) and Deep Space
   colours (Sources/Theme.swift:34-37; model colours Sources/Agents.swift:23-31).
   What stays still is drawn by the app itself and only placed here (docs/command-line.md, "--layer"):
     img/shade-base.webp       the base colour, constellation lines and names, headline, hint, date, legend
     img/shade-twinkle0-3.webp the vault stars of each twinkle phase, at full brightness, on black
     img/shade-icons.webp      the harness symbols, 64 px each, Harness.allCases order
   Everything that moves is drawn here each frame, at most 30 times a second (the app's default
   frame rate), in a 2400x1500 scene, the size of the app render it was checked against.
   Time: t = T0 + s and phase = 40 + s after s seconds, so second 0 is the app's
   `--render … --time 819564600 --phase 40` (img/hero.jpg) and second s is `--time T0+s --phase 40+s`.
   With reduced motion nothing loads and only hero.jpg shows. It pauses while off-screen or hidden.
   For pictures, #shade-at=12.5 holds the map at second 12.5. */
(function () {
  var fig = document.querySelector('.screen.live');
  var canvas = fig && fig.querySelector('canvas');
  if (!canvas || !canvas.getContext || !('IntersectionObserver' in window)) return;
  var reduce = window.matchMedia('(prefers-reduced-motion: reduce)');

  var W = 2400, H = 1500, T0 = 819564600, P0 = 40;
  var FACE = 'system-ui, -apple-system, BlinkMacSystemFont, "Helvetica Neue", Helvetica, Arial, sans-serif';
  var PI = Math.PI, TAU = 2 * PI;

  // ---------- Colours (RGB in 0...1, as Sources/Settings.swift:225-243) ----------
  function hex(h) { var v = parseInt(h, 16); return [(v >> 16 & 255) / 255, (v >> 8 & 255) / 255, (v & 255) / 255]; }
  function mix(a, b, t) { return [a[0] + (b[0] - a[0]) * t, a[1] + (b[1] - a[1]) * t, a[2] + (b[2] - a[2]) * t]; }
  function avg(list) {
    var r = 0, g = 0, b = 0;
    list.forEach(function (c) { r += c[0]; g += c[1]; b += c[2]; });
    return [r / list.length, g / list.length, b / list.length];
  }
  function css(c, a) {
    return 'rgba(' + Math.round(c[0] * 255) + ',' + Math.round(c[1] * 255) + ',' + Math.round(c[2] * 255) + ',' + Math.max(0, Math.min(1, a)) + ')';
  }
  var WHITE = [1, 1, 1];
  var TH = { base: hex('03040A'), ink: WHITE, core: hex('8FA8FF'), motes: hex('BFD4FF'), plate: hex('0A0D18'),
    nebula: [hex('3B2D8F'), hex('0E4C7A'), hex('5A1E6E')] };
  var MODELS = [ // ModelFamily.core, Sources/Agents.swift:35
    { id: 'claude', name: 'Claude', rgb: hex('F08A5D') },
    { id: 'chatgpt', name: 'ChatGPT', rgb: hex('3EE0B0') },
    { id: 'gemini', name: 'Gemini', rgb: hex('5B8DFF') },
    { id: 'mistral', name: 'Mistral', rgb: hex('FFC145') },
    { id: 'local', name: 'Local', rgb: hex('B583FF') }
  ];
  var TINT = {};
  MODELS.forEach(function (m) { TINT[m.id] = m.rgb; });
  // Harness.allCases order (Sources/Agents.swift:50-75) gives the icon cell.
  var HARNESS = {
    claudeCode: { name: 'Claude Code', icon: 0 }, codex: { name: 'Codex', icon: 1 }, craftAgents: { name: 'Craft Agents', icon: 2 },
    antigravity: { name: 'Antigravity', icon: 3 }, geminiCLI: { name: 'Gemini CLI', icon: 4 }, yab: { name: 'Yab', icon: 5 }
  };
  // AgentMonitor.demoSessions, Sources/Agents.swift:527-536.
  var SESSIONS = [
    ['claudeCode', 'claude', 'agentshade', 'editing'],
    ['claudeCode', 'claude', 'dayshade', 'running commands'],
    ['codex', 'chatgpt', 'invoice-service', 'reading'],
    ['craftAgents', 'claude', 'Weekly planning', 'searching'],
    ['craftAgents', 'local', 'Draft newsletter', 'editing'],
    ['craftAgents', 'mistral', 'Translate course', null, false],
    ['antigravity', 'gemini', 'Antigravity', 'editing'],
    ['yab', 'claude', 'Research', 'on the web']
  ].map(function (s) {
    return { harness: s[0], model: s[1], title: s[2], activity: s[3], working: s[4] !== false, id: 'demo-' + s[0] + '-' + s[2] };
  });

  // ---------- Seeded random, as SeededRandom (Sources/Scene.swift) ----------
  var M64 = (BigInt(1) << BigInt(64)) - BigInt(1);
  function seeded(seed) {
    var s = (BigInt(seed) * BigInt('0x9E3779B97F4A7C15') & M64) | BigInt(1);
    var b13 = BigInt(13), b7 = BigInt(7), b17 = BigInt(17), mil = BigInt(1000000);
    return function () {
      s ^= (s << b13) & M64; s ^= s >> b7; s ^= (s << b17) & M64;
      return Number(s % mil) / 1000000;
    };
  }
  function table(seed, n, make) { var g = seeded(seed), out = []; for (var i = 0; i < n; i++) out.push(make(g)); return out; }
  // SceneMemory.dust, .cluster and .grain.
  var DUST = table(11, 220, function (g) {
    var r = 0.16 + Math.pow(g(), 0.8) * 1.0, a = g() * 6.283, size = 0.5 + g() * 1.6, speed = 0.4 + g();
    return { r: r, a: a, size: size, speed: speed, wobble: g() * 6.28 };
  });
  var CLUSTER = table(19, 900, function (g) {
    var z = g() * 2 - 1, th = g() * 2 * PI, rr = Math.sqrt(1 - z * z), r = Math.pow(g(), 2.3);
    return { x: Math.cos(th) * rr * r, y: z * r, z: Math.sin(th) * rr * r, size: 0.5 + Math.pow(g(), 4) * 2.2 };
  });
  function grainTile() {
    var g = seeded(5), c = document.createElement('canvas');
    c.width = c.height = 192;
    var x = c.getContext('2d'), img = x.createImageData(192, 192);
    for (var i = 0; i < 192 * 192; i++) {
      var v = Math.floor(g() * 255);
      img.data[i * 4] = img.data[i * 4 + 1] = img.data[i * 4 + 2] = v; img.data[i * 4 + 3] = 255;
    }
    x.putImageData(img, 0, 0);
    return c;
  }
  // pathSeed (Sources/Scene.swift): the sum of the id's code points, modulo 97.
  function pathSeed(id) { var n = 0; for (var i = 0; i < id.length; i++) n += id.charCodeAt(i); return n % 97; }

  // ---------- The fixed part of the scene (SceneRenderer.draw, all rings fully revealed) ----------
  var center = { x: W / 2, y: H / 2 - H * 0.015 };
  var R = Math.min(W, H) * 0.45, unit = R / 36;
  var r1 = R * 0.34, r2 = R * 0.58, r3 = R * 0.81, r4 = R * 0.975;
  var working = SESSIONS.filter(function (s) { return s.working; });
  var active = {};
  working.forEach(function (s) { active[s.model] = true; });
  var heat = Math.min(1, 0.55 + working.length * 0.09);
  var coreRGB = mix(mix(avg(Object.keys(active).map(function (m) { return TINT[m]; })), TH.core, 0.3), WHITE, 0.25);
  var harnessOrder = ['claudeCode', 'codex', 'craftAgents', 'antigravity'];
  Object.keys(HARNESS).forEach(function (h) {
    if (harnessOrder.indexOf(h) < 0 && SESSIONS.some(function (s) { return s.harness === h; })) harnessOrder.push(h);
  });
  // layoutSessions: grouped in the harness ring's order, then by title (Swift compares code points).
  var shown = SESSIONS.slice().sort(function (a, b) {
    var ra = harnessOrder.indexOf(a.harness), rb = harnessOrder.indexOf(b.harness);
    return ra !== rb ? ra - rb : (a.title < b.title ? -1 : a.title > b.title ? 1 : 0);
  });

  function polar(c, r, a) { return { x: c.x + Math.cos(a) * r, y: c.y + Math.sin(a) * r }; }
  function node(id, angle, radius, rgb, isActive) {
    return { id: id, angle: angle, radius: radius, point: polar(center, radius, angle), rgb: rgb, active: isActive };
  }

  // ---------- Drawing ----------
  var ctx = canvas.getContext('2d');
  var images = {}, grain = null;

  function circle(x, y, r) { ctx.beginPath(); ctx.arc(x, y, Math.max(0, r), 0, TAU); }
  function radial(p, r, stops) {
    var g = ctx.createRadialGradient(p.x, p.y, 0, p.x, p.y, Math.max(0.001, r));
    stops.forEach(function (s, i) { g.addColorStop(i / (stops.length - 1), s); });
    return g;
  }
  function glow(p, r, rgb, a) { // SceneRenderer.glow, additive
    circle(p.x, p.y, r);
    ctx.fillStyle = radial(p, r, [css(rgb, a), css(rgb, a * 0.25), css(rgb, 0)]);
    ctx.fill();
  }
  function font(size, weight) { return weight + ' ' + size + 'px ' + FACE; }
  // SF's ascent and descent per point of size: a line box is 1.186 em, its centre 0.359 em above the baseline.
  var ASC = 0.952, LINE = 1.186, MID = 0.359;
  function tracked(text, tracking) { return ctx.measureText(text).width + tracking * text.length; }
  function fillTracked(text, x, y, tracking) {
    if ('letterSpacing' in ctx) { ctx.letterSpacing = tracking + 'px'; ctx.fillText(text, x, y); ctx.letterSpacing = '0px'; return; }
    for (var i = 0; i < text.length; i++) { ctx.fillText(text[i], x, y); x += ctx.measureText(text[i]).width + tracking; }
  }

  // SceneRenderer.label: title (and activity) pushed outward from the centre along the node's direction.
  function label(text, sub, p, angle, offset, color, subColor, size) {
    var dx = Math.cos(angle), dy = Math.sin(angle);
    var title = text.toUpperCase(), tr = size * 0.16, subSize = size * 0.86;
    ctx.font = font(size, 600);
    var w = tracked(title, tr);
    if (sub) { ctx.font = font(subSize, 400); w = Math.max(w, ctx.measureText(sub).width); }
    var h = LINE * size + (sub ? LINE * subSize : 0);
    w = Math.ceil(w); h = Math.ceil(h); // SwiftUI sizes text in whole points
    var x = p.x + dx * offset - (0.5 - dx * 0.5) * w, y = p.y + dy * offset - (0.5 - dy * 0.5) * h;
    ctx.font = font(size, 600); ctx.fillStyle = color;
    fillTracked(title, x, y + ASC * size, tr);
    if (sub) { ctx.font = font(subSize, 400); ctx.fillStyle = subColor; ctx.fillText(sub, x, y + LINE * size + ASC * subSize); }
  }

  // SceneRenderer.curvedText: letters along a circle, centred on angle `at`, reading clockwise.
  function curvedText(text, radius, at, size, color, tracking, maxArc) {
    ctx.font = font(size, 600); ctx.fillStyle = color; ctx.textAlign = 'center';
    var widths = [], total = 0;
    // SwiftUI measures each letter in whole points, rounded up (ResolvedText.measure).
    for (var i = 0; i < text.length; i++) { var w = Math.ceil(ctx.measureText(text[i]).width) + tracking; widths.push(w); total += w; }
    var arc = Math.min(maxArc || PI, total / radius), a = at - arc / 2;
    for (i = 0; i < text.length; i++) {
      var step = widths[i] / radius;
      if (a + step > at + arc / 2 + 0.001) break;
      var mid = a + step / 2;
      ctx.save();
      ctx.translate(center.x + Math.cos(mid) * radius, center.y + Math.sin(mid) * radius);
      ctx.rotate(mid + PI / 2);
      ctx.fillText(text[i], 0, MID * size);
      ctx.restore();
      a += step;
    }
    ctx.textAlign = 'left';
  }

  // SceneRenderer.backdrop: slow nebulae, tinted by the models at work, added onto the base colour.
  function backdrop(t) {
    var a = 0.13 + 0.08 * heat;
    [[0, 0, 1.25, coreRGB],
     [0.42 * Math.sin(t * 0.021), 0.3 * Math.cos(t * 0.017), 0.9, TH.nebula[0]],
     [-0.5 * Math.cos(t * 0.013), -0.25 * Math.sin(t * 0.019), 0.85, TH.nebula[1]],
     [0.55 * Math.cos(t * 0.011 + 2), 0.4 * Math.sin(t * 0.015 + 1), 0.7, mix(coreRGB, TH.nebula[2], 0.6)]
    ].forEach(function (b) {
      var p = { x: center.x + b[0] * R, y: center.y + b[1] * R }, rr = b[2] * R;
      circle(p.x, p.y, rr);
      ctx.fillStyle = radial(p, rr, [css(b[3], a), css(b[3], a * 0.35), css(b[3], 0)]);
      ctx.fill();
    });
  }

  // Text in tabular digits (.monospacedDigit()), left edge at x, baseline at y.
  function tabular(text, x, y, tr) {
    var digit = 0, i;
    for (i = 0; i <= 9; i++) digit = Math.max(digit, ctx.measureText(String(i)).width);
    var widths = [], total = 0;
    for (i = 0; i < text.length; i++) {
      var w = (/\d/.test(text[i]) ? digit : ctx.measureText(text[i]).width) + tr;
      widths.push(w); total += w;
    }
    if (x === null) x = W / 2 - Math.ceil(total) / 2;
    ctx.textAlign = 'center';
    for (i = 0; i < text.length; i++) { ctx.fillText(text[i], x + (widths[i] - tr) / 2, y); x += widths[i]; }
    ctx.textAlign = 'left';
  }
  function two(n) { return (n < 10 ? '0' : '') + n; }

  // SceneRenderer.captions: the clock, top left, and the line under the headline with the counts and the time
  // since the agents started (the render starts it 754 seconds before). The rest of the captions is in the base.
  function captions(s) {
    var side = Math.min(W, H), big = side > 700 ? Math.max(13, side * 0.018) : side * 0.02;
    var bottom = H - Math.max(unit * 2.2, H * 0.05), size = big * 0.62;
    var e = Math.floor(754 + s);
    var harnesses = {}, models = {};
    working.forEach(function (w) { harnesses[w.harness] = 1; models[w.model] = 1; });
    var text = working.length + ' sessions  \u00b7  ' + Object.keys(harnesses).length + ' harnesses  \u00b7  ' +
      Object.keys(models).length + ' models  \u00b7  ' + two(Math.floor(e / 3600)) + ':' + two(Math.floor(e / 60) % 60) + ':' + two(e % 60);
    ctx.font = font(size, 400); ctx.fillStyle = css(TH.ink, 0.5);
    tabular(text, null, bottom - big * 0.6 + MID * size, big * 0.06);
    // The render's clock read 17:50 at second 0 (its Mac's time zone); it moves on a minute at a time.
    var m = 17 * 60 + 50 + Math.floor(s / 60), clock = big * 1.7;
    ctx.font = font(clock, 200); ctx.fillStyle = css(TH.ink, 0.72);
    tabular(two(Math.floor(m / 60) % 24) + ':' + two(m % 60), Math.max(unit * 2, W * 0.035), Math.max(unit * 2, H * 0.05) + ASC * clock, 0);
  }

  // SceneRenderer.dust, orbit motion (Deep Space): Kepler-ish, inner motes faster.
  function dust(phase) {
    var count = Math.floor(DUST.length * Math.min(1.5, 1) / 1.5 * (0.6 + heat * 0.6));
    ctx.fillStyle = css(TH.motes, 1);
    for (var i = 0; i < count; i++) {
      var d = DUST[i], sz = d.size * R / 600;
      var ang = d.a + phase * 0.03 * d.speed / Math.pow(d.r, 1.5);
      var r = d.r * R * (1 + 0.02 * Math.sin(phase * 0.05 + d.wobble));
      ctx.globalAlpha = 0.32 * Math.min(1, (d.r - 0.16) * 4);
      circle(center.x + Math.cos(ang) * r, center.y + Math.sin(ang) * r * 0.98, sz);
      ctx.fill();
    }
    ctx.globalAlpha = 1;
  }

  // SceneRenderer.rings: faint circle, a lit arc sweeping round, fine dashes, the ring's name.
  function rings(phase) {
    var names = ['MODELS', 'HARNESSES', 'SESSIONS'];
    [r1, r2, r3].forEach(function (r, i) {
      circle(center.x, center.y, r);
      ctx.strokeStyle = css(TH.ink, 0.07); ctx.lineWidth = Math.max(0.5, unit * 0.05); ctx.stroke();
      var start = phase * (i % 2 === 0 ? 0.02 : -0.016) + i * 2.1;
      var g = ctx.createConicGradient(start, center.x, center.y);
      g.addColorStop(0, css(TH.ink, 0)); g.addColorStop(1, css(TH.ink, 0.32));
      ctx.beginPath(); ctx.arc(center.x, center.y, r, start, start + 70 * PI / 180);
      ctx.strokeStyle = g; ctx.lineWidth = Math.max(1, unit * 0.09); ctx.lineCap = 'round'; ctx.stroke(); ctx.lineCap = 'butt';
      circle(center.x, center.y, r - unit * 0.45);
      ctx.setLineDash([unit * 0.06, unit * 1.1]); ctx.lineDashOffset = phase * unit * 0.05;
      ctx.strokeStyle = css(TH.ink, 0.05); ctx.lineWidth = unit * 0.12; ctx.stroke();
      ctx.setLineDash([]); ctx.lineDashOffset = 0;
      curvedText(names[i], r + unit * 0.55, -2.25 + i * 0.05, unit * 0.5, css(TH.ink, 0.34), unit * 0.38);
    });
  }

  // SceneRenderer.hud: the outer dial of ticks with its telemetry, turning slowly the other way.
  function hud(phase) {
    var rot = -phase * 0.25 * PI / 180, minor = new Path2D(), major = new Path2D();
    for (var i = 0; i < 180; i++) {
      var a = i / 180 * TAU + rot, big = i % 15 === 0, len = big ? unit * 0.9 : unit * 0.35;
      var p0 = polar(center, r4, a), p1 = polar(center, r4 - len, a), path = big ? major : minor;
      path.moveTo(p0.x, p0.y); path.lineTo(p1.x, p1.y);
    }
    ctx.strokeStyle = css(TH.ink, 0.11); ctx.lineWidth = Math.max(0.5, unit * 0.05); ctx.stroke(minor);
    ctx.strokeStyle = css(TH.ink, 0.28); ctx.lineWidth = Math.max(0.8, unit * 0.08); ctx.stroke(major);
    circle(center.x, center.y, r4);
    ctx.strokeStyle = css(TH.ink, 0.09); ctx.lineWidth = Math.max(0.5, unit * 0.05); ctx.stroke();
    var line = 'AGENTSHADE   ·   ' + working.length + ' AGENTS WORKING   ·   SCREEN PROTECTED   ·   ';
    curvedText(line + line, r4 + unit * 0.75, rot - 1.2, unit * 0.46, css(TH.ink, 0.3), unit * 0.34, TAU * 0.92);
  }

  function pointOn(pts, u) {
    var f = u * (pts.length - 1), i = Math.min(pts.length - 2, Math.floor(f)), w = f - i;
    return { x: pts[i].x + (pts[i + 1].x - pts[i].x) * w, y: pts[i].y + (pts[i + 1].y - pts[i].y) * w };
  }

  // SceneRenderer.connect, spiral paths: eased turn between rings, three strokes, three pulses flowing inward.
  function connect(from, to, rgb, t, strength, flowing, seed, straight) {
    if (strength <= 0.01) return;
    var d = (to.angle - from.angle) % TAU;
    if (d > PI) d -= TAU;
    if (d < -PI) d += TAU;
    var pts = [];
    if (straight) pts = [from.point, to.point];
    else for (var i = 0; i <= 36; i++) {
      var u = i / 36, e = u * u * (3 - 2 * u);
      pts.push(polar(center, from.radius + (to.radius - from.radius) * u, from.angle + d * e));
    }
    ctx.beginPath(); ctx.moveTo(pts[0].x, pts[0].y);
    for (i = 1; i < pts.length; i++) ctx.lineTo(pts[i].x, pts[i].y);
    ctx.lineCap = 'round'; ctx.lineJoin = 'round';
    ctx.strokeStyle = css(rgb, 0.07 * strength); ctx.lineWidth = unit * 0.55; ctx.stroke();
    ctx.strokeStyle = css(rgb, 0.16 * strength); ctx.lineWidth = unit * 0.2; ctx.stroke();
    ctx.strokeStyle = css(mix(rgb, WHITE, 0.4), 0.55 * strength); ctx.lineWidth = Math.max(0.7, unit * 0.045); ctx.stroke();
    ctx.lineCap = 'butt'; ctx.lineJoin = 'miter';
    if (!flowing) return;
    for (var k = 0; k < 3; k++) {
      var uu = (t * 0.32 + seed * 0.137 + k / 3) % 1, pos = pointOn(pts, uu), fade = Math.sin(uu * PI), rr = unit * 0.55;
      circle(pos.x, pos.y, rr);
      ctx.fillStyle = radial(pos, rr, [css(mix(rgb, WHITE, 0.6), 0.9 * fade * strength), css(rgb, 0)]);
      ctx.fill();
    }
  }

  // SceneRenderer.core: bloom, the turning cluster of stars, flares on the beat, orbiting arcs.
  function core(t) {
    var breath = 0.5 + 0.5 * Math.sin(t * (0.9 + heat * 0.9));
    [[0.62, 0.13], [0.3, 0.2], [0.12, 0.34]].forEach(function (b) {
      var rr = R * b[0] * (0.92 + 0.08 * breath);
      circle(center.x, center.y, rr);
      ctx.fillStyle = radial(center, rr, [css(mix(coreRGB, WHITE, 0.3), b[1] * (0.7 + 0.3 * heat)), css(coreRGB, b[1] * 0.3), css(coreRGB, 0)]);
      ctx.fill();
    });
    var rs = R * 0.21, yaw = t * 0.12, tilt = 0.42 + 0.08 * Math.sin(t * 0.05), px = R / 600;
    var cy = Math.cos(yaw), sy = Math.sin(yaw), ct = Math.cos(tilt), st = Math.sin(tilt);
    var layers = [new Path2D(), new Path2D(), new Path2D()], flares = [];
    var beat = Math.floor(t * 2.5), every = Math.max(9, Math.floor(60 - heat * 40));
    for (var n = 0; n < CLUSTER.length; n++) {
      var s = CLUSTER[n];
      var x = s.x * cy + s.z * sy, z0 = -s.x * sy + s.z * cy;
      var y = s.y * ct - z0 * st, z = (s.y * st + z0 * ct + 1) / 2;
      var qx = center.x + x * rs, qy = center.y + y * rs, r = s.size * px * (0.6 + z * 0.8);
      var path = layers[Math.min(2, Math.floor(z * 3))];
      path.moveTo(qx + r, qy); path.arc(qx, qy, r, 0, TAU);
      if ((n * 2654435761 + beat * 40503) % every === 0) flares.push({ x: qx, y: qy });
    }
    layers.forEach(function (p, i) { ctx.fillStyle = css(mix(coreRGB, WHITE, 0.45 + 0.2 * i), 0.28 + 0.3 * i); ctx.fill(p); });
    var fr = px * 9 * Math.sin((t * 2.5 - beat) * PI);
    flares.forEach(function (q) {
      circle(q.x, q.y, fr);
      ctx.fillStyle = radial(q, fr, [css(WHITE, 0.85), css(coreRGB, 0)]);
      ctx.fill();
    });
    [[1.12, 0.5, 110], [1.24, -0.33, 70], [1.36, 0.21, 150]].forEach(function (o, i) {
      var start = (t * o[1] + i * 2) % TAU; // canvas arcs need small angles; t is about 8e8 seconds
      ctx.beginPath(); ctx.arc(center.x, center.y, rs * o[0], start, start + o[2] * PI / 180);
      ctx.strokeStyle = css(mix(coreRGB, WHITE, 0.5), 0.3); ctx.lineWidth = Math.max(0.8, R / 700); ctx.lineCap = 'round';
      ctx.stroke(); ctx.lineCap = 'butt';
    });
  }

  function modelNode(n, t, count) {
    var lit = n.active ? 1 : 0.32, pulse = n.active ? 0.85 + 0.15 * Math.sin(t * 2.2 + n.angle * 3) : 1;
    ctx.globalCompositeOperation = 'lighter';
    glow(n.point, unit * 2.6 * pulse, n.rgb, 0.55 * lit);
    ctx.globalCompositeOperation = 'source-over';
    var r = unit * 0.62;
    circle(n.point.x, n.point.y, r);
    ctx.fillStyle = radial(n.point, r, [css(mix(n.rgb, WHITE, 0.7), 0.5 + 0.5 * lit), css(n.rgb, lit)]);
    ctx.fill();
    circle(n.point.x, n.point.y, unit * 1.15);
    ctx.strokeStyle = css(n.rgb, 0.55 * lit); ctx.lineWidth = Math.max(0.6, unit * 0.06); ctx.stroke();
    if (n.active) {
      ctx.globalCompositeOperation = 'lighter';
      for (var i = 0; i < Math.min(count, 6); i++) {
        glow(polar(n.point, unit * 1.15, t * 1.4 + i / Math.max(1, count) * TAU), unit * 0.32, mix(n.rgb, WHITE, 0.5), 0.9);
      }
      ctx.globalCompositeOperation = 'source-over';
    }
    label(n.name, count > 0 ? count + ' working' : null, n.point, n.angle, unit * 1.7,
      css(TH.ink, 0.4 + 0.5 * lit), css(n.rgb, 0.85), unit * 0.56);
  }

  function harnessNode(n, count) {
    var lit = n.active ? 1 : 0.35, r = unit * 1.35, p = n.point;
    if (n.active) { ctx.globalCompositeOperation = 'lighter'; glow(p, unit * 3, n.rgb, 0.4); ctx.globalCompositeOperation = 'source-over'; }
    ctx.beginPath();
    for (var i = 0; i < 6; i++) { var q = polar(p, r, i / 6 * TAU + n.angle); if (i === 0) ctx.moveTo(q.x, q.y); else ctx.lineTo(q.x, q.y); }
    ctx.closePath();
    ctx.fillStyle = css(TH.plate, 0.85); ctx.fill();
    var g = ctx.createLinearGradient(p.x - r, p.y - r, p.x + r, p.y + r);
    g.addColorStop(0, css(mix(n.rgb, WHITE, 0.5), 0.9 * lit)); g.addColorStop(1, css(n.rgb, 0.35 * lit));
    ctx.strokeStyle = g; ctx.lineWidth = Math.max(0.8, unit * 0.08); ctx.stroke();
    var side = unit * 1.05;
    ctx.globalAlpha = 0.45 + 0.55 * lit;
    ctx.drawImage(images.icons, HARNESS[n.id].icon * 64, 0, 64, 64, p.x - side / 2, p.y - side / 2, side, side);
    ctx.globalAlpha = 1;
    label(HARNESS[n.id].name, count > 0 ? count + (count === 1 ? ' session' : ' sessions') : null, p, n.angle, unit * 1.9,
      css(TH.ink, 0.42 + 0.5 * lit), css(n.rgb, 0.85), unit * 0.54);
  }

  function sessionNode(n, s, t) {
    var lit = n.active ? 1 : 0.4, p = n.point;
    if (n.active) {
      ctx.globalCompositeOperation = 'lighter';
      glow(p, unit * 1.6 * (0.85 + 0.15 * Math.sin(t * 3 + n.angle * 5)), n.rgb, 0.6);
      ctx.globalCompositeOperation = 'source-over';
    }
    var r = unit * 0.36;
    ctx.beginPath();
    for (var i = 0; i < 4; i++) { var q = polar(p, r * (i % 2 === 0 ? 1.4 : 1), i / 4 * TAU + n.angle); if (i === 0) ctx.moveTo(q.x, q.y); else ctx.lineTo(q.x, q.y); }
    ctx.closePath();
    ctx.fillStyle = css(mix(n.rgb, WHITE, 0.45), 0.4 + 0.6 * lit); ctx.fill();
    label(s.title, s.working ? (s.activity || 'thinking') : 'done', p, n.angle, unit * 1.0,
      css(TH.ink, 0.4 + 0.5 * lit), css(mix(n.rgb, WHITE, 0.2), 0.8), unit * 0.48);
  }

  function draw(s) {
    var t = T0 + s, phase = P0 + s; // phase advances by rotation (1) per second, Scene.swift:172
    var k = canvas.width / W;
    ctx.setTransform(k, 0, 0, k, 0, 0);
    ctx.globalCompositeOperation = 'source-over';
    ctx.drawImage(images.base, 0, 0, W, H);
    ctx.globalCompositeOperation = 'lighter';
    backdrop(t);

    // The vault's stars: each twinkle phase brightens and dims as in SceneRenderer.vaultSky.
    ctx.globalCompositeOperation = 'lighter';
    for (var tw = 0; tw < 4; tw++) {
      ctx.globalAlpha = 0.7 + 0.3 * Math.sin(t * (0.7 + tw * 0.23) + tw * 1.7);
      ctx.drawImage(images.twinkle[tw], 0, 0, W, H);
    }
    ctx.globalAlpha = 1;
    dust(phase);
    ctx.globalCompositeOperation = 'source-over';

    // All rings turn the same way at slightly different speeds, Scene.swift:202.
    var spin1 = phase * 0.9 * PI / 180, spin2 = phase * 0.62 * PI / 180, spin3 = phase * 0.42 * PI / 180;
    var modelNodes = MODELS.map(function (m, i) {
      var n = node(m.id, -PI / 2 + i / MODELS.length * TAU + spin1, r1, m.rgb, !!active[m.id]);
      n.name = m.name;
      return n;
    });
    var harnessNodes = harnessOrder.map(function (h, i) {
      var mine = working.filter(function (s) { return s.harness === h; }), set = {};
      mine.forEach(function (s) { set[s.model] = true; });
      var rgb = mine.length ? avg(Object.keys(set).map(function (m) { return TINT[m]; })) : mix(TH.ink, TH.base, 0.3);
      return node(h, -PI / 2 + (i + 0.5) / Math.max(1, harnessOrder.length) * TAU + spin2, r2, rgb, mine.length > 0);
    });
    var sessionNodes = shown.map(function (s, i) {
      var slot = -PI / 2 + (i + 0.5) / Math.max(1, shown.length) * TAU;
      return node(s.id, slot + spin3, r3, s.working ? TINT[s.model] : mix(TH.ink, TH.base, 0.45), s.working);
    });
    function find(list, id) { for (var i = 0; i < list.length; i++) if (list[i].id === id) return list[i]; }

    rings(phase);
    hud(phase);

    // Light paths: session to harness to model to core, added like light.
    ctx.globalCompositeOperation = 'lighter';
    shown.forEach(function (s, i) {
      connect(sessionNodes[i], find(harnessNodes, s.harness), TINT[s.model], t, s.working ? 1 : 0.25, s.working, pathSeed(s.id));
    });
    var pairs = [];
    SESSIONS.forEach(function (s) {
      var key = s.harness + '|' + s.model;
      if (pairs.indexOf(key) >= 0) return;
      pairs.push(key);
      var live = SESSIONS.some(function (o) { return o.working && o.harness === s.harness && o.model === s.model; });
      connect(find(harnessNodes, s.harness), find(modelNodes, s.model), TINT[s.model], t, live ? 1 : 0.25, live, pairs.length * 13);
    });
    modelNodes.forEach(function (m) {
      if (!SESSIONS.some(function (s) { return s.model === m.id; })) return;
      var target = { angle: m.angle, radius: R * 0.17, point: polar(center, R * 0.17, m.angle) };
      connect(m, target, m.rgb, t, m.active ? 1 : 0.25, m.active, m.angle * 10, true);
    });
    core(t);
    ctx.globalCompositeOperation = 'source-over';

    modelNodes.forEach(function (n) { modelNode(n, t, working.filter(function (s) { return s.model === n.id; }).length); });
    harnessNodes.forEach(function (n) { harnessNode(n, working.filter(function (s) { return s.harness === n.id; }).length); });
    sessionNodes.forEach(function (n, i) { sessionNode(n, shown[i], t); });
    captions(s);

    // SceneRenderer.finish: the vignette, then the film grain (grain 0.35), jittered 24 times a second.
    var far = Math.hypot(W, H) / 2, v = ctx.createRadialGradient(center.x, center.y, 0, center.x, center.y, far);
    v.addColorStop(0, 'rgba(0,0,0,0)'); v.addColorStop(0.5, 'rgba(0,0,0,0)'); v.addColorStop(1, 'rgba(0,0,0,0.75)');
    ctx.fillStyle = v; ctx.fillRect(0, 0, W, H);
    if (grain && grain.setTransform) {
      var f = Math.floor(t * 24), sc = Math.max(1, W / 1800);
      grain.setTransform(new DOMMatrix([sc, 0, 0, sc, (f % 7) * 23, (f % 5) * 31]));
      ctx.globalCompositeOperation = 'overlay'; ctx.globalAlpha = 0.35 * 0.22;
      ctx.fillStyle = grain; ctx.fillRect(0, 0, W, H);
      ctx.globalAlpha = 1; ctx.globalCompositeOperation = 'source-over';
    }
  }

  // ---------- Playing ----------
  var onScreen = false, loaded = false, started = false, ready = false, frame = 0, last = 0, clock = 0;
  var hold = /shade-at=([\d.]+)/.exec(location.hash);

  function size() {
    var w = Math.round(canvas.clientWidth * Math.min(2, window.devicePixelRatio || 1));
    if (w > 0 && canvas.width !== w) { canvas.width = w; canvas.height = Math.round(w * H / W); }
  }
  function running() { return ready && onScreen && !document.hidden && !reduce.matches && !hold; }
  function tick(now) {
    frame = 0;
    if (!running()) { last = 0; return; }
    if (!last) last = now;
    else if (now - last >= 1000 / 30 - 2) {
      clock += Math.min(0.1, (now - last) / 1000); // as the app (Scene.swift:170), a long gap moves at most 0.1 s
      last = now;
      size();
      draw(clock);
    }
    frame = requestAnimationFrame(tick);
  }
  function resume() { if (running() && !frame) { last = 0; frame = requestAnimationFrame(tick); } }

  function load(src) {
    var img = new Image();
    img.src = src;
    return img.decode().then(function () { return img; });
  }
  function start() {
    if (started || reduce.matches || !loaded || !onScreen) return;
    started = true;
    var names = ['base', 'icons', 'twinkle0', 'twinkle1', 'twinkle2', 'twinkle3'];
    Promise.all(names.map(function (n) { return load('img/shade-' + n + '.webp'); })).then(function (list) {
      images.base = list[0]; images.icons = list[1]; images.twinkle = list.slice(2);
      grain = ctx.createPattern(grainTile(), 'repeat');
      ready = true;
      size();
      if (hold) clock = parseFloat(hold[1]);
      draw(clock);
      fig.classList.add('on');
      resume();
    }, function () { /* a layer failed: keep the still */ });
  }

  new IntersectionObserver(function (entries) {
    onScreen = entries[entries.length - 1].isIntersecting;
    start();
    resume();
  }).observe(fig);
  document.addEventListener('visibilitychange', resume);
  reduce.addEventListener('change', function () {
    fig.classList.toggle('on', ready && !reduce.matches);
    start();
    resume();
  });
  // A second after load, so the layers never compete with what the page needs first.
  function afterLoad() { setTimeout(function () { loaded = true; start(); }, 1000); }
  if (document.readyState === 'complete') afterLoad();
  else window.addEventListener('load', afterLoad);
})();
