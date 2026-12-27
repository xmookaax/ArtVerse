import 'dart:io';
import 'dart:ui' as ui;

import 'package:art_verse/main.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets(
    'Tour, guest library, artwork details, save, restore and settings',
    (t) async {
      SharedPreferences.setMockInitialValues({});
      t.view.physicalSize = const Size(390, 844);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      const capture = bool.fromEnvironment('CAPTURE');
      {
        await t.runAsync(() async {
          for (final entry in {
            'Sans': 'assets/dmsans-DMSans.ttf',
            'Display': 'assets/dmserifdisplay-DMSerifDisplay-Regular.ttf',
            'MaterialIcons': 'fonts/MaterialIcons-Regular.otf',
          }.entries) {
            await (FontLoader(
              entry.key,
            )..addFont(rootBundle.load(entry.value))).load();
          }
        });
      }
      final key = GlobalKey();
      await t.pumpWidget(
        RepaintBoundary(key: key, child: const ArtVerse(offline: true)),
      );
      Future<void> shot(String name) async {
        if (!capture) return;
        Directory('screenshots').createSync(recursive: true);
        await t.runAsync(
          () => Future<void>.delayed(const Duration(milliseconds: 250)),
        );
        await t.pump();
        await t.runAsync(() async {
          final boundary =
              key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
          final image = await boundary.toImage(pixelRatio: 2);
          final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
          File('screenshots/$name.png')
              .writeAsBytesSync(bytes!.buffer.asUint8List());
          image.dispose();
        });
      }

      Future<void> tap(Finder f) async {
        await t.ensureVisible(f.first);
        await t.pumpAndSettle();
        await t.tap(f.first);
        await t.pumpAndSettle();
      }

      Future<void> text(String s) => tap(find.text(s));
      await t.pump(const Duration(seconds: 1));
      await shot('01-splash');
      await t.pump(const Duration(seconds: 1));
      await t.pumpAndSettle();
      await shot('02-welcome');
      await text('Next');
      await text('Next');
      await text('Get started');
      expect(lib.prefs.getBool('seen'), true);
      await shot('03-login');
      await text('Create an account');
      await shot('04-signup');
      await t.pageBack();
      await t.pumpAndSettle();
      await text('Explore as guest');
      await shot('05-home');
      await text('Explore');
      await shot('06-departments');
      await text('European Paintings');
      await shot('06b-gallery');
      await t.pageBack();
      await t.pumpAndSettle();
      await text('Search');
      await shot('07-search');
      await text('Wheat Field with Cypresses');
      // Asset decoding uses the real event loop, outside the widget test clock.
      await t.runAsync(
        () => precacheImage(
          const AssetImage('assets/436535.jpg'),
          t.element(find.byType(Details)),
        ),
      );
      await t.pump();
      await shot('08-details');
      await tap(find.byTooltip('Zoom'));
      await t.pumpAndSettle();
      await shot('08b-viewer');
      await t.tapAt(const Offset(195, 420));
      await t.pump(const Duration(milliseconds: 90));
      await t.tapAt(const Offset(195, 420));
      await t.pumpAndSettle();
      await shot('08c-zoom');
      await tap(find.byIcon(Icons.close));
      await t.pumpAndSettle();
      await tap(find.byTooltip('Like'));
      await text('Save to collection');
      await shot('08d-save');
      await text('New collection');
      await t.enterText(find.byType(TextField).last, 'Landscapes');
      await shot('08e-name');
      await text('Create');
      await t.pump(const Duration(seconds: 5));
      await t.pumpAndSettle();
      await t.pageBack();
      await t.pumpAndSettle();
      await text('Saved');
      expect(lib.shelves['likes']!.ids, [436535]);
      await shot('09-saved');
      await text('Landscapes');
      await shot('10-collection');
      await t.pageBack();
      await t.pumpAndSettle();
      await text('Profile');
      await text('Dark theme');
      await shot('11-profile');
      await text('Leave guest mode');
      await text('Explore as guest');
      expect(lib.shelves.values.last.ids, [436535]);
      expect(lib.dark, true);
      expect(met.local('van gogh', 11).length, greaterThan(3));
    },
  );
}
