## Unreleased

- Match the segmented thumb's two theme-aware surface draws and full-strength
  dispersion while its lens grows. The track and custom glass recipes are unchanged.

- Allow four independent circular corners on glass surfaces, press decorations
  and their fallbacks. Existing uniform radius presets remain unchanged.
- Add a top-rounded sheet toggle to the example playground.

## 0.1.3

- Restore verbatim Apache-2.0 license text so license detection works.

## 0.1.2

- Shorten `description` to the pub.dev 60–180 character limit.

## 0.1.1

- `dart format` pass across the package; no behavior changes.

## 0.1.0

Initial extraction.

- `GlassSurface` / `GlassPressSurface` / `LiquidSwipeSurface` — refractive glass
  surfaces with interactive springs (Kyant `backdrop` optics port)
- `GlassSegmentedControl` — capsule selector with a refractive thumb
  (Kyant `LiquidBottomTabs`/`DampedDragAnimation` port)
- `GlassMaterials` recipes + `GlassTheme`/`GlassThemeData` tinting
- `GlassDialog`/`GlassPanel`, `showGlassMenu`/`GlassMenuButton`/`GlassSelect`,
  `GlassNavigationSurface`
- `ReducedTransparencyScope` accessibility fallback; honest non-Impeller fallback
- `liquid_glass.frag` + `glass_highlight.frag` runtime-effect shaders
