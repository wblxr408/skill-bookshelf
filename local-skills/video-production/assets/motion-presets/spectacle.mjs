/** Seekable shot controls. Times are seconds on the caller's timeline. */
function check(valid, message) {
  if (!valid) throw new RangeError(message);
}

function smooth(x) {
  x = Math.max(0, Math.min(1, x));
  return x * x * (3 - 2 * x);
}

/** Paired xyz triples in the same space. spread is a distance, twist is in radians. */
export function createScatterGather(from, to, {
  start = 0, duration = 1.6, spread = 0.6, twist = 1.15, stagger = 0.16, seed = 71,
} = {}) {
  check([start, duration, spread, twist, stagger].every(Number.isFinite) &&
    duration > 0 && spread >= 0 && stagger >= 0 && stagger < 1 && Number.isSafeInteger(seed),
    'Invalid particle timing, displacement or seed');
  check(from instanceof Float32Array && to instanceof Float32Array && from.length > 0 &&
    from.length % 3 === 0 && from.length === to.length &&
    from.every(Number.isFinite) && to.every(Number.isFinite), 'Expected matching finite xyz Float32Arrays');
  const a = from.slice(), b = to.slice();
  const offsets = new Float32Array(a.length);
  const delay = new Float32Array(a.length / 3);
  let state = seed >>> 0;
  function rand() {
    state = (Math.imul(state, 1664525) + 1013904223) >>> 0;
    return state / 4294967296;
  }
  let cx = 0, cy = 0;
  for (let i = 0; i < a.length; i += 3) {
    cx += a[i];
    cy += a[i + 1];
  }
  cx /= delay.length;
  cy /= delay.length;
  for (let i = 0; i < a.length; i += 3) {
    const x = a[i] - cx, y = a[i + 1] - cy;
    const az = (x || y ? Math.atan2(y, x) : rand() * 2 * Math.PI) + (rand() - 0.5) * 1.4;
    const depth = rand() * 1.8 - 0.9;
    const radius = spread * (0.35 + rand() * 0.65);
    const planar = radius * Math.sqrt(1 - depth * depth);
    offsets[i] = Math.cos(az) * planar;
    offsets[i + 1] = Math.sin(az) * planar;
    offsets[i + 2] = radius * depth;
    delay[i / 3] = rand() * stagger;
  }
  return (time, out = new Float32Array(a.length)) => {
    check(Number.isFinite(time) && out instanceof Float32Array && out.length === a.length,
      'Expected finite time and a matching Float32Array');
    if (time <= start || time >= start + duration) {
      out.set(time <= start ? a : b);
      return out;
    }
    const phase = (time - start) / duration;
    for (let i = 0; i < a.length; i += 3) {
      const u = smooth((phase - delay[i / 3]) / (1 - stagger));
      const extent = 4 * u * (1 - u);
      const angle = u * twist;
      const c = Math.cos(angle) * extent, s = Math.sin(angle) * extent;
      out[i] = (1 - u) * a[i] + u * b[i] + c * offsets[i] - s * offsets[i + 1];
      out[i + 1] = (1 - u) * a[i + 1] + u * b[i + 1] + s * offsets[i] + c * offsets[i + 1];
      out[i + 2] = (1 - u) * a[i + 2] + u * b[i + 2] + extent * offsets[i + 2];
    }
    return out;
  };
}

/** Return normalized left and right edges of a continuous, full-size center shot. */
export function triptychAt(time, {
  start = 0, open = 0.32, hold = 0.65, close = 0.42, side = 0.32, stagger = 0.07,
} = {}) {
  check([time, start, open, hold, close, side, stagger].every(Number.isFinite) &&
    open > 0 && hold >= 0 && close > 0 && side > 0 && side < 0.5 && stagger >= 0,
    'Invalid triptych timing or side width');
  const t = time - start;
  const release = open + stagger + hold;
  function width(local) {
    return side * smooth(local / open) * (1 - smooth((local - release) / close));
  }
  return [width(t), 1 - width(t - stagger)];
}

/** Per-strip source times from left to right. Each strip moves forward even while regrouping. */
export function timeSlicesAt(time, {
  start = 0, duration = 1.5, count = 9, delay = 0.22,
} = {}) {
  check([time, start, duration, delay].every(Number.isFinite) && duration > 0 &&
    Number.isSafeInteger(count) && count >= 2 && Math.abs(delay) * Math.PI < duration,
    'Use at least two strips and a delay smaller than duration / PI in magnitude');
  // The maximum absolute slope of sin²(pi*t/duration) is pi/duration.
  const phase = (time - start) / duration;
  const offset = phase <= 0 || phase >= 1 ? 0 : delay * Math.sin(Math.PI * phase) ** 2;
  return Array.from({length: count}, (_, i) => time + offset * (2 * i / (count - 1) - 1));
}
