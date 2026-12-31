import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:prova/assistente_permessi.dart';

void main() {
  setUpAll(() async {
    for (final f in ['Regular', 'Bold']) {
      final d = File('/usr/share/fonts/truetype/dejavu/DejaVuSans${f == 'Bold' ? '-Bold' : ''}.ttf').readAsBytesSync();
      await (FontLoader('Prova')..addFont(Future.value(ByteData.view(d.buffer)))).load();
    }
  });
  for (final scuro in [false, true]) {
    testWidgets('percorso scuro=$scuro', (t) async {
      t.view.physicalSize = const Size(800, 600);
      t.view.devicePixelRatio = 1;
      var c = false, s = false, chiuso = false;
      final log = <String>[];
      Widget w(bool inApp) => MaterialApp(
          theme: ThemeData(fontFamily: 'Prova', brightness: scuro ? Brightness.dark : Brightness.light),
          home: Scaffold(body: AssistentePermessi(key: ValueKey(inApp), inApplicazioni: inApp,
            controlloAttivo: () => c, schermoAttivo: () => s,
            chiediControllo: () async => log.add('controllo'), chiediSchermo: () async => log.add('schermo'),
            ripristina: (p) async => log.add('ripristina ${p.name}'), riavvia: () async => log.add('riavvia'),
            chiudi: () => chiuso = true, nonServe: () => log.add('nonServe'))));
      Future<void> foto(String n) async {
        await t.runAsync(() => precacheImage(const AssetImage('assets/icon.png'), t.element(find.byType(AssistentePermessi))));
        await t.pump();
        await expectLater(find.byType(MaterialApp), matchesGoldenFile('foto/$n-${scuro ? 'scuro' : 'chiaro'}.png'));
      }
      await t.pumpWidget(w(false)); await foto('0');
      expect(log, isEmpty);
      await t.pumpWidget(w(true)); await t.pump(); await foto('1');
      expect(log, ['controllo']);
      await t.tap(find.textContaining('Ripristina')); await t.pump();
      expect(log, ['controllo', 'ripristina controllo', 'controllo']);
      c = true; await t.pump(const Duration(seconds: 2)); await foto('2');
      expect(log.last, 'schermo');
      await t.tap(find.textContaining('riavvia')); expect(log.last, 'riavvia');
      s = true; await t.pump(const Duration(seconds: 2)); await foto('3');
      await t.tap(find.text('Continua')); expect(chiuso, true);
    });
  }
}
