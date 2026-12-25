import 'dart:io';
import 'dart:ui' as ui;
// Use the legacy import for Flutter 3.24 compatibility.
// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:group_date_poll/group_date_poll.dart';
import '../example/lib/gallery.dart' as gallery;
import '../example/lib/ballot.dart';
import '../example/lib/dinner.dart';
import '../example/lib/vote_form.dart';

void main() {
  // Only screenshot generation uses the SDK fonts and writes files.
  const fonts = String.fromEnvironment('GALLERY_FONTS');
  if (fonts.isNotEmpty) {
    TestWidgetsFlutterBinding.ensureInitialized();
    setUpAll(() async {
      Future<ByteData> font(String name) async =>
          ByteData.sublistView(await File('$fonts/$name').readAsBytes());
      await (FontLoader('Roboto')
            ..addFont(font('Roboto-Regular.ttf'))
            ..addFont(font('Roboto-Medium.ttf'))
            ..addFont(font('Roboto-Bold.ttf')))
          .load();
      await (FontLoader('MaterialIcons')
            ..addFont(font('MaterialIcons-Regular.otf')))
          .load();
    });
  }

  final art = MemoryImage(File('example/assets/pasta.png').readAsBytesSync());
  final faces =
      MemoryImage(File('example/assets/guests.png').readAsBytesSync());
  final lake = MemoryImage(File('example/assets/lake.png').readAsBytesSync());
  for (final view in gallery.GalleryView.values) {
    testWidgets('gallery · ${view.name}', (tester) async {
      if (fonts.isNotEmpty) {
        debugDisableShadows = false;
        addTearDown(() => debugDisableShadows = true);
      }
      final width = fonts.isNotEmpty ? gallery.galleryWidth(view) : 375.0;
      await tester.binding.setSurfaceSize(Size(width, 1800));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      final key = GlobalKey();
      final voting = view == gallery.GalleryView.vote;
      var poll = voting ? invitation() : dinnerPoll();
      Future<void> show({Widget? loaded}) => tester.pumpWidget(MaterialApp(
            theme: dinnerTheme(fontFamily: fonts.isNotEmpty ? 'Roboto' : null),
            home: Scaffold(
              body: SingleChildScrollView(
                child: RepaintBoundary(
                  key: key,
                  child: ColoredBox(
                    color: const Color(0xffe3e9f5),
                    child: loaded != null
                        ? DinnerPanel(art: art, child: loaded)
                        : StatefulBuilder(
                            builder: (context, update) => gallery.galleryPanel(
                                view, poll, (next) => update(() => poll = next),
                                art: art, faces: faces, lake: lake)),
                  ),
                ),
              ),
            ),
          ));
      await show();
      await tester.runAsync(() async {
        for (final image in [art, faces, lake]) {
          await precacheImage(image, key.currentContext!);
        }
      });
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      Future<void> capture(String name) async {
        if (fonts.isEmpty) return;
        final boundary =
            key.currentContext!.findRenderObject()! as RenderRepaintBoundary;
        await tester.runAsync(() async {
          final image = await boundary.toImage(pixelRatio: 2);
          final png = await image.toByteData(format: ui.ImageByteFormat.png);
          final file = File('docs/gallery/$name.png');
          await file.parent.create(recursive: true);
          await file.writeAsBytes(png!.buffer.asUint8List());
          image.dispose();
        });
      }

      if (voting) {
        Future<void> tap(String id) async {
          await tester.tap(find.byKey(ValueKey(id)));
          await tester.pumpAndSettle();
        }

        final save = find.byWidgetPredicate((widget) => widget is FilledButton);
        expect(tester.widget<FilledButton>(save).onPressed, isNull);
        await tap('fri-no');
        await tap('sat-yes');
        await tap('sun-maybe');
        // Draft edits leave the parent's saved votes unchanged.
        expect(poll.ballots['Lia'], isNull);
        await capture('vote');
        await tester.tap(save);
        await tester.pumpAndSettle();
        expect(poll.ballots['Lia'], dinnerPoll().ballots['Lia']);
        expect(find.text('Sat, Jan 9 · 19:00'), findsOneWidget);
        await capture('saved');
        // Rebuild the screen with the saved ballot as the initial selection.
        final raw = encodeBallot(poll, 'Lia');
        poll = restoreBallot(invitation(), 'Lia', raw);
        await show(loaded: GroupDatePoll(poll: poll));
        await tester.pumpAndSettle();
        expect(find.byType(ChoiceChip), findsNothing);
        expect(find.text('Best'), findsOneWidget);
        await capture('loaded-results');
        await show(
            loaded: VoteForm(
          poll: poll,
          restored: true,
          onSubmit: (next) async => poll = next,
        ));
        await tester.pumpAndSettle();
        expect(find.text('Your saved answers are selected.'), findsOneWidget);
        expect(find.text('3/3'), findsOneWidget);
        await capture('restored');
        await tester.tap(save);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Edit votes'));
        await tester.pumpAndSettle();
        await tap('fri-no');
        expect(tester.widget<FilledButton>(save).onPressed, isNull);
        await tap('fri-yes');
        await tester.tap(save);
        await tester.pumpAndSettle();
        expect(poll.best.single.slot.id, 'fri');
        expect(tester.takeException(), isNull);
      } else {
        await capture(view.name);
      }

      if (view == gallery.GalleryView.theme) {
        final chip = tester.widget<ChoiceChip>(find.byType(ChoiceChip).first);
        expect(chip.avatar, isA<Icon>());
        expect(chip.showCheckmark, isFalse);
      }
      if (view == gallery.GalleryView.tickets ||
          view == gallery.GalleryView.chat) {
        final first = view == gallery.GalleryView.tickets
            ? find.byType(TextButton).first
            : find.byType(FilledButton).first;
        await tester.tap(first);
        await tester.pumpAndSettle();
        expect(poll.best.single.slot.id, 'fri');
        await tester.tap(first);
        await tester.pumpAndSettle();
        expect(poll.ballots['Lia']?['fri'], isNull);
      }
    });
  }
}
