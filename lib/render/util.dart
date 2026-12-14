import 'dart:math' as math;

/// Video length in seconds. Every template uses the same timeline.
const double kDuration = 15.0;

/// Logical canvas the renderer draws on (9:16, WhatsApp status size).
const double kW = 1000;
const double kH = 1000 * 16 / 9;

/// Deterministic pseudo random number in [0, 1) for particle [i], channel [k].
/// Keeps preview and export identical without storing particle state.
double rnd(int i, int k) {
  var h = (i * 374761393 + k * 668265263) & 0x7fffffff;
  h = ((h ^ (h >> 13)) * 1274126177) & 0x7fffffff;
  h = h ^ (h >> 16);
  return (h & 0xffff) / 0x10000;
}

double clamp01(double v) => v < 0 ? 0 : (v > 1 ? 1 : v);

double easeOutCubic(double t) {
  t = clamp01(t);
  return 1 - math.pow(1 - t, 3).toDouble();
}

double easeInOutSine(double t) => -(math.cos(math.pi * clamp01(t)) - 1) / 2;

double easeOutBack(double t) {
  t = clamp01(t);
  const c1 = 1.70158;
  const c3 = c1 + 1;
  return 1 + c3 * math.pow(t - 1, 3) + c1 * math.pow(t - 1, 2);
}

/// Progress of an animation that starts at [start] and lasts [dur] seconds.
double prog(double t, double start, double dur) => clamp01((t - start) / dur);

/// Visibility of a scene shown between [start] and [end] with crossfades.
double sceneAlpha(double t, double start, double end,
    {double fadeIn = 0.6, double fadeOut = 0.5, bool last = false}) {
  if (t < start || (!last && t > end)) return 0;
  final a = clamp01((t - start) / fadeIn);
  final b = last ? 1.0 : clamp01((end - t) / fadeOut);
  return math.min(a, b);
}
