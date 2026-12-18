/** Camera paths for a right-handed, Y-up scene. All angles returned in degrees.
 * Sample by absolute time in seconds. The caller owns rendering, focus and occlusion.
 */
const {sin, cos, PI, tan, atan} = Math;
const rad = PI / 180;
const zero = [0, 0, 0];
const add = (a, b) => a.map((v, i) => v + b[i]);
const smooth = t => t * t * (3 - 2 * t);
const ring = (deg, r, y) => [r * sin(deg * rad), y, r * cos(deg * rad)];
const pose = (position, target = zero, fov = 46, roll = 0, up = [0, 1, 0]) =>
  ({position, target, fov, roll, up});
const tracking = new Set(['lead', 'chase', 'parallel', 'overtake']);

const paths = {
  diagonal: u => pose([-2.7 + 3.15*u, 1.55 - 1.25*u, 7.2 - 4.8*u]),
  reveal: u => pose([.25*u, .25 + 3.2*u*u, 2.1 + 6.5*u], [0, .4*u, 0], 42 + 10*u),
  truck: u => {
    const x = 5*u - 2.5;
    return pose([x, .6, 5.5], [x, .1, 0], 54);
  },
  pedestal: u => {
    const y = 3.5*u - .65;
    return pose([0, y, 5], [0, y, 0], 50);
  },
  crane: u => {
    const arm = (78 - 86*u) * rad;
    return pose([0, .95 + 4*sin(arm), 6.8 - 4*cos(arm)], [0, .7*(1-u), 0]);
  },
  orbit: u => pose(ring(130*u - 65, 4.6, .8), zero, 39),
  helix: u => pose(ring(-45 + 255*u, 6.3 - 3*u, 4.1*u - .45), [0, 1.1*u, 0], 49),
  'dolly-zoom': u => {
    const z = 3 + 5*u;
    return pose([0, 0, z], zero, 2*atan(3*tan(30*rad)/z)/rad);
  },
  overhead: u => {
    const z = 3 - 6*u;
    return pose([0, 7, z], [0, 0, z], 49, 0, [0, 0, -1]);
  },
  dive: u => {
    const pitch = (83 - 74*u*u) * rad;
    const d = 18 * Math.pow(2.55/18, u);
    return pose(ring(-44 + 60*u, d*cos(pitch), d*sin(pitch)), zero,
      55 - 9*u, -7*sin(2*PI*u));
  },
  lead: (u, p) => pose(add(p, [.2, .32, -3.5]), p, 40),
  chase: (u, p) => pose(add(p, [-.42, .74, 4.6 - 1.7*u]), p, 55),
  parallel: (u, p) => pose(add(p, [4.7, .3, .15]), p, 41),
  overtake: (u, p) => pose(add(p, [2.4, .5, 4 - 8*u]), p, 53),
  handoff: u => pose([4*u - 2, .65, 4.8], [3.4*smooth(u)-1.7, 0, 0], 37),
  whip: u => {
    const eye = [0, .3, 4.5];
    const pan = (smooth(smooth(u)) - .5) * 112 * rad;
    return pose(eye, add(eye, [5*sin(pan), -.3, -5*cos(pan)]), 48);
  },
  tilt: u => {
    const pitch = (-16 + 78*u) * rad;
    const eye = [0, .08, 3.6];
    return pose(eye, add(eye, [0, 4*sin(pitch), -4*cos(pitch)]), 43);
  },
  roll: u => pose([0, 0, 5.2 - 2.1*u], zero, 50, 180*u),
  slalom: u => {
    const a = 2*PI*u, x = 1.18*sin(a), z = 7 - 14*u;
    return pose([x, .15, z], [x + .92*cos(a), .1, z - 3.1], 67, 16*sin(a));
  },
  'fly-through': u => {
    const z = 5.4 - 10.8*u, h = Math.max(0, 2*u-1);
    return pose([0, 1.8*(1-u)**3 - .225 + 1.7*h*h, z], [0, .1 + 3*h*h, z-4], 60);
  },
};

function validatePoint(v) {
  if (!Array.isArray(v) || v.length !== 3 || ![v[0],v[1],v[2]].every(Number.isFinite)) {
    throw new RangeError('Expected [x, y, z] with finite coordinates');
  }
}

export const cameraMoves = Object.freeze(Object.keys(paths));

/** origin in world units, heading in degrees. follow(t) returns a LOCAL position.
 * Use linear timing for a continuous pass, smooth timing for isolated shots.
 */
export function createCameraMove(name, {
  origin = zero, scale = 1, heading = 0, start = 0, duration = 3, timing = 'smooth', follow,
} = {}) {
  if (!cameraMoves.includes(name)) throw new RangeError('Unknown camera move');
  validatePoint(origin);
  if (![scale, heading, start, duration].every(Number.isFinite) || scale <= 0 || duration <= 0 ||
      !['smooth','linear'].includes(timing)) throw new RangeError('Invalid camera placement or timing');
  if (follow !== undefined && (!tracking.has(name) || typeof follow !== 'function')) {
    throw new RangeError('follow is available on tracking moves only');
  }
  const anchor = origin.slice();
  const c = cos(heading*rad), s = sin(heading*rad);
  const rotate = ([x, y, z]) => [c*x + s*z, y, c*z - s*x];
  const world = point => rotate(point).map((x,i) => anchor[i] + scale*x);
  return time => {
    if (!Number.isFinite(time)) throw new RangeError('Expected time in seconds');
    const t = Math.max(start, Math.min(start + duration, time));
    const phase = Math.max(0, Math.min(1, (t-start) / duration));
    const u = timing === 'linear' ? phase : smooth(phase);
    const subject = follow ? follow(t) : [0, 0, 4 - 8*u];
    validatePoint(subject);
    const cam = paths[name](u, subject);
    return {...cam, position: world(cam.position), target: world(cam.target), up: rotate(cam.up)};
  };
}
