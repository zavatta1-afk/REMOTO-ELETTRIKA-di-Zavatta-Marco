// Collega la guida ai permessi alle funzioni di RustDesk.
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_hbb/common.dart';
import 'package:flutter_hbb/models/platform_model.dart';

import 'assistente_permessi.dart';

const _idApp = '@ID_APP@';
const _nonServe = 'elettrika-solo-controllo';
const _pagina =
    'x-apple.systempreferences:com.apple.preference.security?Privacy_';

bool _aperto = false;

Future<void> _esegui(String programma, List<String> argomenti) async {
  try {
    await Process.run(programma, argomenti);
  } catch (e) {
    debugPrint('$programma: $e');
  }
}

/// Percorso di REMOTO-ELETTRIKA.app
String _app() => File(Platform.resolvedExecutable).parent.parent.parent.path;

Future<void> mostraAssistentePermessi(BuildContext context,
    {bool forza = false}) async {
  if (!isMacOS || _aperto || !context.mounted) return;
  if (!forza && bind.mainGetLocalOption(key: _nonServe) == 'Y') return;
  controllo() => bind.mainIsProcessTrusted(prompt: false);
  schermo() => bind.mainIsCanScreenRecording(prompt: false);
  if (controllo() && schermo()) return;
  _aperto = true;
  try {
    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (finestra) => AssistentePermessi(
        inApplicazioni: _app().contains('/Applications/'),
        controlloAttivo: controllo,
        schermoAttivo: schermo,
        chiediControllo: () async {
          bind.mainIsProcessTrusted(prompt: true);
          await _esegui('/usr/bin/open', ['${_pagina}Accessibility']);
        },
        chiediSchermo: () async {
          bind.mainIsCanScreenRecording(prompt: true);
          await _esegui('/usr/bin/open', ['${_pagina}ScreenCapture']);
        },
        ripristina: (passo) => _esegui('/usr/bin/tccutil', [
          'reset',
          passo == PassoPermessi.controllo ? 'Accessibility' : 'ScreenCapture',
          _idApp
        ]),
        riavvia: () async {
          await Process.start(
              '/bin/sh', ['-c', 'sleep 1; exec /usr/bin/open "\$0"', _app()],
              mode: ProcessStartMode.detached);
          exit(0);
        },
        chiudi: () => Navigator.of(finestra).pop(),
        nonServe: () {
          bind.mainSetLocalOption(key: _nonServe, value: 'Y');
          Navigator.of(finestra).pop();
        },
      ),
    );
  } finally {
    _aperto = false;
  }
}
