import 'dart:convert';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:enrollment_sys_app/core/app_theme.dart';
import 'package:enrollment_sys_app/widgets/photo_crop_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

const _onePixelPng =
    'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNk+A8AAQUBAScY42YAAAAASUVORK5CYII=';

Future<Uint8List> _widePng() async {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder);
  canvas.drawRect(
    const Rect.fromLTWH(0, 0, 80, 40),
    Paint()..color = Colors.red,
  );
  canvas.drawRect(
    const Rect.fromLTWH(0, 0, 20, 40),
    Paint()..color = Colors.blue,
  );
  final picture = recorder.endRecording();
  final image = await picture.toImage(80, 40);
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  return data!.buffer.asUint8List();
}

void main() {
  testWidgets('the crop dialog returns PNG bytes', (tester) async {
    final input = base64Decode(_onePixelPng);
    Uint8List? result;
    late BuildContext pageContext;

    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Builder(
          builder: (context) {
            pageContext = context;
            return const Scaffold(body: SizedBox());
          },
        ),
      ),
    );

    await tester.runAsync(() async {
      showPhotoCropDialog(pageContext, input).then((value) => result = value);
      await Future<void>.delayed(const Duration(milliseconds: 200));
    });
    await tester.pumpAndSettle();
    expect(find.text('Fit your picture'), findsOneWidget);

    await tester.tap(find.text('Use photo'));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 500)),
    );
    await tester.pumpAndSettle();

    expect(result, isNotNull);
    expect(result!.sublist(0, 8), [137, 80, 78, 71, 13, 10, 26, 10]);
  });

  testWidgets('wide photos can be repositioned and zoomed', (tester) async {
    late Uint8List input;
    Uint8List? result;
    late BuildContext pageContext;

    await tester.runAsync(() async => input = await _widePng());
    await tester.pumpWidget(
      MaterialApp(
        theme: AppTheme.light,
        home: Builder(
          builder: (context) {
            pageContext = context;
            return const Scaffold(body: SizedBox());
          },
        ),
      ),
    );

    await tester.runAsync(() async {
      showPhotoCropDialog(pageContext, input).then((value) => result = value);
      await Future<void>.delayed(const Duration(milliseconds: 200));
    });
    await tester.pumpAndSettle();

    final slider = find.byType(Slider);
    expect(slider, findsOneWidget);
    final before = tester.widget<Slider>(slider).value;
    await tester.drag(slider, const Offset(80, 0));
    await tester.pumpAndSettle();
    expect(tester.widget<Slider>(slider).value, greaterThan(before));

    await tester.drag(
      find.byKey(const Key('photo-crop-preview')),
      const Offset(30, 0),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);

    await tester.ensureVisible(find.text('Use photo'));
    await tester.tap(find.text('Use photo'));
    await tester.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 500)),
    );
    await tester.pumpAndSettle();

    expect(result, isNotNull);
    await tester.runAsync(() async {
      final cropped = await decodeImageFromList(result!);
      expect(cropped.width, 512);
      expect(cropped.height, 512);
    });
  });
}
