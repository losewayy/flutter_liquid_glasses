import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_liquid_glasses/flutter_liquid_glasses.dart';

void main() {
  const corners = GlassCornerRadii(
    topLeft: 0,
    topRight: 8,
    bottomRight: 16,
    bottomLeft: 24,
  );
  const params = GlassParams(cornerRadii: corners);

  test('names, copy/reset and size clamps stay aligned at fractional DPR', () {
    expect(params.copyWith(glowAlpha: .2).cornerRadii, corners);
    expect(params.copyWith(cornerRadius: 12).cornerRadii, isNull);
    expect(params, isNot(params.copyWith(cornerRadius: 20)));
    expect(
      params,
      GlassParams(
        cornerRadii: GlassCornerRadii(
          topRight: 8,
          bottomRight: 16,
          bottomLeft: 24,
        ),
      ),
    );
    for (final dpr in [1.0, 1.25, 1.75, 2.0]) {
      final r = params
          .toPhysical(dpr)
          .borderRadius
          .toRRect(Rect.fromLTWH(0, 0, 80 * dpr, 20 * dpr));
      expect(
        [r.tlRadiusX, r.trRadiusX, r.brRadiusX, r.blRadiusX],
        [0.0, 8 * dpr, 10 * dpr, 10 * dpr],
      );
    }
  });

  testWidgets(
    'content and press decorations clip top-rounded sheets without shrinking square bottom corners',
    (tester) async {
      const p = GlassParams(
        cornerRadii: GlassCornerRadii(topLeft: 24, topRight: 24),
      );
      for (final reduced in [true, false]) {
        for (final press in [true, false]) {
          const content = SizedBox(
            width: 100,
            height: 32,
            child: ColoredBox(color: Colors.red),
          );
          await tester.pumpWidget(
            MaterialApp(
              home: Center(
                child: ReducedTransparencyScope(
                  reduceTransparency: reduced,
                  child: press
                      ? const GlassPressSurface(
                          params: p,
                          interactive: false,
                          child: content,
                        )
                      : const GlassSurface(params: p, child: content),
                ),
              ),
            ),
          );
          final clips = tester.widgetList<ClipRRect>(find.byType(ClipRRect));
          expect(clips, isNotEmpty);
          for (final clip in clips) {
            final r = clip.borderRadius
                .resolve(TextDirection.ltr)
                .toRRect(const Rect.fromLTWH(0, 0, 100, 32));
            expect(
              [r.tlRadiusX, r.trRadiusX, r.brRadiusX, r.blRadiusX],
              [16, 16, 0, 0],
            );
          }
          expect(tester.takeException(), isNull);
        }
      }
    },
  );

  testWidgets('lens shader alpha identifies all four corner slots', (
    tester,
  ) async {
    await tester.runAsync(() async {
      const rect = Rect.fromLTWH(0, 0, 64, 64);
      final sourceRecorder = ui.PictureRecorder();
      Canvas(sourceRecorder).drawRect(rect, Paint()..color = Colors.white);
      final sourcePicture = sourceRecorder.endRecording();
      final source = await sourcePicture.toImage(64, 64);
      final program = await ui.FragmentProgram.fromAsset(
        'shaders/liquid_glass.frag',
      );
      final shader = program.fragmentShader();
      final recorder = ui.PictureRecorder();
      params
          .copyWith(refractionHeight: 0, saturation: 1)
          .bind(shader, 0, 0, 64, 64);
      shader
        ..setFloat(0, 64)
        ..setFloat(1, 64)
        ..setImageSampler(0, source);
      Canvas(recorder).drawRect(rect, Paint()..shader = shader);
      final picture = recorder.endRecording();
      final image = await picture.toImage(64, 64);
      try {
        final bytes = (await image.toByteData())!;
        int alpha(int x, int y) => bytes.getUint8((y * 64 + x) * 4 + 3);
        expect(
          [alpha(1, 1), alpha(62, 1), alpha(62, 62), alpha(1, 62)],
          [255, 0, 0, 0],
        );
        expect(
          [alpha(3, 3), alpha(60, 3), alpha(60, 60), alpha(3, 60)],
          [255, 255, 0, 0],
        );
        expect(
          [alpha(5, 5), alpha(58, 5), alpha(58, 58), alpha(5, 58)],
          [255, 255, 255, 0],
        );
      } finally {
        image.dispose();
        picture.dispose();
        shader.dispose();
        source.dispose();
        sourcePicture.dispose();
      }
    });
    expect(tester.takeException(), isNull);
  });
}
