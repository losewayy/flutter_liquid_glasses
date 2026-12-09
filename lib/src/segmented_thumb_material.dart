import 'dart:ui' show Brightness;

import 'glass_params.dart';

/// Internal material of Kyant's LiquidBottomTabs indicator (not the track).
GlassParams segmentedThumbMaterial({
  required Brightness brightness,
  required double progress,
  required double trackHeight,
  required double thumbHeight,
}) {
  assert(progress >= 0 && progress <= 1);
  final hs = trackHeight / 64;
  // Original onDrawSurface paints the theme-dependent dim layer FIRST,
  // then a black press layer over it. Fold into one straight-alpha color.
  final dim = .10 * (1 - progress);
  final black = .03 * progress;
  final visibleDim = dim * (1 - black);
  final alpha = black + visibleDim; // positive over the whole [0, 1] interval
  final gray = brightness == Brightness.dark ? visibleDim / alpha : 0.0;
  return GlassParams(
    cornerRadius: thumbHeight / 2,
    refractionHeight: 10 * hs * progress,
    refractionAmount: -14 * hs * progress,
    // Upstream enables dispersion; lens geometry, not channel spread,
    // ramps in. At rest the zero-height lens does not sample any fringe.
    chromatic: 1,
    saturation: 1,
    surfaceColor: [gray, gray, gray, alpha],
    highlightStroke: .5,
    highlightAlpha: .5 * progress,
    shadowAlpha: .1 * progress,
    shadowBlur: 24 * hs,
    shadowOffsetY: 4 * hs,
  );
}
