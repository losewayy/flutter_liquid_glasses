import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_liquid_glasses/flutter_liquid_glasses.dart';
import 'package:flutter_liquid_glasses/src/segmented_thumb_material.dart';

Widget _app({required int selected, required ValueChanged<int> onChanged}) {
  return GlassTheme(
    data: const GlassThemeData(),
    child: Directionality(
      textDirection: TextDirection.ltr,
      child: Center(
        child: SizedBox(
          width: 300,
          child: GlassSegmentedControl<int>(
            segments: const [
              GlassSegment(value: 0, label: 'L'),
              GlassSegment(value: 1, label: 'C'),
              GlassSegment(value: 2, label: 'R'),
            ],
            selected: selected,
            onChanged: onChanged,
          ),
        ),
      ),
    ),
  );
}

void main() {
  test('thumb material equals two sequential source-over draws', () {
    for (final brightness in Brightness.values) {
      for (final p in [0.0, .5, 1.0]) {
        final m = segmentedThumbMaterial(
          brightness: brightness,
          progress: p,
          trackHeight: 64,
          thumbHeight: 56,
        );
        final a = m.surfaceColor[3];
        final dimGray = brightness == Brightness.dark ? 1.0 : 0.0;
        for (final background in [0.0, .31, 1.0]) {
          final dimmed =
              background * (1 - .10 * (1 - p)) + dimGray * .10 * (1 - p);
          for (final channel in m.surfaceColor.take(3)) {
            expect(
              background * (1 - a) + channel * a,
              closeTo(dimmed * (1 - .03 * p), 1e-12),
            );
          }
        }
        expect(a, closeTo(1 - (1 - .10 * (1 - p)) * (1 - .03 * p), 1e-12));
        expect(m.refractionHeight, 10 * p);
        expect(m.refractionAmount, -14 * p);
        expect(m.chromatic, 1);
      }
    }
  });

  testWidgets(
    'live thumb follows brightness and keeps its full fringe during press',
    (tester) async {
      GlassParams thumb() => tester
          .widgetList<GlassSurface>(
            find.descendant(
              of: find.byType(GlassSegmentedControl<int>),
              matching: find.byType(GlassSurface),
            ),
          )
          .last
          .params;
      for (final brightness in Brightness.values) {
        await tester.pumpWidget(
          MediaQuery(
            key: ValueKey(brightness),
            data: MediaQueryData(platformBrightness: brightness),
            child: _app(selected: 0, onChanged: (_) {}),
          ),
        );
        final idle = thumb();
        // A release spring can settle a fraction above zero.
        expect(
          idle.surfaceColor.take(3),
          everyElement(
            closeTo(brightness == Brightness.light ? 0.0 : 1.0, 1e-7),
          ),
        );
        expect(idle.surfaceColor[3], closeTo(.10, 1e-7));
        expect(idle.refractionHeight, closeTo(0, 1e-5));
        final gesture = await tester.startGesture(
          tester.getRect(find.byType(GlassSegmentedControl<int>)).centerLeft +
              const Offset(30, 0),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 16));
        final middle = thumb();
        // The default 36dp track scales the native 10dp lens height by 36/64.
        final press = middle.refractionHeight / (10 * 36 / 64);
        expect(press, allOf(greaterThan(0), lessThan(1)));
        expect(middle.chromatic, 1);
        expect(
          middle.surfaceColor[3],
          closeTo(1 - (1 - .1 * (1 - press)) * (1 - .03 * press), 1e-12),
        );
        expect(
          middle.surfaceColor[0],
          brightness == Brightness.light ? 0.0 : isPositive,
        );
        await tester.pumpAndSettle();
        expect(thumb().surfaceColor[3], closeTo(.03, 1e-4));
        await gesture.up();
        await tester.pumpAndSettle();
      }
    },
  );

  testWidgets('tap on a segment fires onChanged with its value', (
    tester,
  ) async {
    int? selected;
    await tester.pumpWidget(_app(selected: 1, onChanged: (v) => selected = v));
    final rect = tester.getRect(find.byType(GlassSegmentedControl<int>));
    await tester.tapAt(rect.centerRight - const Offset(10, 0));
    expect(selected, 2);
  });

  testWidgets('horizontal drag ends on the nearest segment', (tester) async {
    int? selected;
    await tester.pumpWidget(_app(selected: 0, onChanged: (v) => selected = v));
    final rect = tester.getRect(find.byType(GlassSegmentedControl<int>));
    final gesture = await tester.startGesture(
      rect.centerLeft + const Offset(10, 0),
    );
    await gesture.moveBy(const Offset(210, 0));
    await gesture.up();
    expect(selected, 2);
    await tester.pump(const Duration(seconds: 1));
  });

  testWidgets('press inflates the thumb past the track on both axes', (
    tester,
  ) async {
    await tester.pumpWidget(_app(selected: 0, onChanged: (_) {}));
    final rect = tester.getRect(find.byType(GlassSegmentedControl<int>));
    // Hold a press (no release) so pressProgress saturates.
    final gesture = await tester.startGesture(rect.center);
    // Hold until the springs fully settle — deterministic geometry.
    await tester.pumpAndSettle();

    final control = tester.widget<Stack>(
      find.descendant(
        of: find.byType(GlassSegmentedControl<int>),
        matching: find.byType(Stack),
      ),
    );
    // Stack order: track, labels, thumb — thumb is topmost so its lens
    // refracts the label beneath it.
    expect(control.children.length, 3);

    // The thumb is the last Positioned → find its GlassSurface rect.
    final surfaces = find.descendant(
      of: find.byType(GlassSegmentedControl<int>),
      matching: find.byType(GlassSurface),
    );
    expect(surfaces, findsNWidgets(2)); // track glass + thumb glass
    final thumbRect = tester.getRect(surfaces.last);
    final trackRect = tester.getRect(surfaces.first);

    // Pressed thumb = (78/64)·trackHeight → protrudes above and below.
    expect(thumbRect.top, lessThan(trackRect.top));
    expect(thumbRect.bottom, greaterThan(trackRect.bottom));
    expect(thumbRect.height, greaterThan(trackRect.height));
    // Two-axis: width also grows past its segment slot.
    final segW = (rect.width - 6) / 3;
    expect(thumbRect.width, greaterThan(segW * 1.2));
    // Finite geometry — no NaN poisoning.
    expect(thumbRect.top.isFinite, isTrue);

    await gesture.up();
    await tester.pumpAndSettle();
  });

  testWidgets('thumb does not inherit the track press scale', (tester) async {
    await tester.pumpWidget(_app(selected: 0, onChanged: (_) {}));
    final rect = tester.getRect(find.byType(GlassSegmentedControl<int>));
    final gesture = await tester.startGesture(rect.center);
    await tester.pumpAndSettle();

    // The container scale (1+16/W·p) wraps track + labels. The thumb's own
    // scale Transform is its nearest Transform ancestor — verify no ancestor
    // Transform sits between the control and the thumb's own scale.
    final surfaces = find.descendant(
      of: find.byType(GlassSegmentedControl<int>),
      matching: find.byType(GlassSurface),
    );
    final thumbSurface = surfaces.last;
    final thumbRect = tester.getRect(thumbSurface);
    // If the container scale reached the thumb, height would exceed
    // 1.39·1.08·30 ≈ 45px on the 36px track. Thumb height = 78/64·36 ≈ 43.9.
    expect(thumbRect.height, lessThan(44.5));
    expect(thumbRect.height, greaterThan(40));

    await gesture.up();
    await tester.pumpAndSettle();
  });

  testWidgets('reduced motion snaps without crashing', (tester) async {
    tester.binding.platformDispatcher.accessibilityFeaturesTestValue =
        FakeAccessibilityFeatures.allOn;
    int? selected;
    await tester.pumpWidget(_app(selected: 0, onChanged: (v) => selected = v));
    final rect = tester.getRect(find.byType(GlassSegmentedControl<int>));
    await tester.tapAt(rect.centerRight - const Offset(10, 0));
    await tester.pump();
    expect(selected, 2);
    addTearDown(() {
      tester.binding.platformDispatcher.clearAccessibilityFeaturesTestValue();
    });
  });
}
