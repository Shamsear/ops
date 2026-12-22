import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:timemaps_app/dev/overflow_gallery.dart';
import 'package:timemaps_app/theme/app_theme.dart';

void main() {
  final widths = [320.0, 360.0, 390.0, 430.0, 840.0];
  final textScales = [1.0, 1.3, 1.5];
  final themes = [
    ('light', AppTheme.lightTheme),
    ('dark', AppTheme.darkTheme),
  ];

  for (final (themeName, themeData) in themes) {
    for (final width in widths) {
      for (final scale in textScales) {
        testWidgets(
          'Zero overflow ($themeName) ${width.toInt()}px @ ${scale}x',
          (tester) async {
            FlutterErrorDetails? overflowErr;
            final originalOnError = FlutterError.onError;
            FlutterError.onError = (details) {
              if (details.toString().contains('overflowed by')) {
                overflowErr = details;
              }
              originalOnError?.call(details);
            };

            tester.view.physicalSize = Size(width, 900);
            tester.view.devicePixelRatio = 1.0;
            addTearDown(() {
              tester.view.resetPhysicalSize();
              tester.view.resetDevicePixelRatio();
              FlutterError.onError = originalOnError;
            });

            await tester.pumpWidget(
              MaterialApp(
                theme: themeData,
                home: MediaQuery(
                  data: MediaQueryData(
                    size: Size(width, 900),
                    textScaler: TextScaler.linear(scale),
                  ),
                  child: const OverflowGalleryScreen(),
                ),
              ),
            );
            await tester.pump(const Duration(milliseconds: 250));

            expect(
              overflowErr,
              isNull,
              reason: 'Overflow on $themeName ${width.toInt()}px @ ${scale}x: $overflowErr',
            );
          },
        );
      }
    }
  }
}
