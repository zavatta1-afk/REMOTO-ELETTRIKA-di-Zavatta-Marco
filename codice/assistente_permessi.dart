// REMOTO ELETTRIKA: guida ai permessi del Mac.
// macOS non lascia che un'app si dia i permessi da sola: questa finestra apre la
// pagina giusta, mostra cosa premere e va avanti appena il permesso e' attivo.
import 'dart:async';

import 'package:flutter/material.dart';

enum PassoPermessi { sposta, controllo, schermo, fatto }

class AssistentePermessi extends StatefulWidget {
  /// Vero se l'app e' nella cartella Applicazioni.
  final bool inApplicazioni;

  /// Dicono se il permesso e' attivo.
  final bool Function() controlloAttivo;
  final bool Function() schermoAttivo;

  /// Fanno comparire l'app nell'elenco e aprono la pagina delle Impostazioni.
  final Future<void> Function() chiediControllo;
  final Future<void> Function() chiediSchermo;

  /// Cancella il permesso di questa sola app, se e' rimasto quello di una versione vecchia.
  final Future<void> Function(PassoPermessi) ripristina;
  final Future<void> Function() riavvia;
  final VoidCallback chiudi;
  final VoidCallback nonServe;

  const AssistentePermessi({
    Key? key,
    required this.inApplicazioni,
    required this.controlloAttivo,
    required this.schermoAttivo,
    required this.chiediControllo,
    required this.chiediSchermo,
    required this.ripristina,
    required this.riavvia,
    required this.chiudi,
    required this.nonServe,
  }) : super(key: key);

  @override
  State<AssistentePermessi> createState() => _AssistentePermessiState();
}

class _AssistentePermessiState extends State<AssistentePermessi> {
  static const _ambra = Color(0xFFFFB400);
  static const _blu = Color(0xFF10243E);
  static const _verde = Color(0xFF2E9E5B);

  Timer? _timer;
  late PassoPermessi _passo;

  @override
  void initState() {
    super.initState();
    _passo = _calcola();
    WidgetsBinding.instance.addPostFrameCallback((_) => _chiedi());
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _aggiorna());
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  // Il controllo viene prima: dopo quello dello schermo il Mac fa riaprire l'app,
  // che cosi' riparte con entrambi i permessi.
  PassoPermessi _calcola() {
    if (!widget.inApplicazioni) return PassoPermessi.sposta;
    if (!widget.controlloAttivo()) return PassoPermessi.controllo;
    if (!widget.schermoAttivo()) return PassoPermessi.schermo;
    return PassoPermessi.fatto;
  }

  void _aggiorna() {
    final nuovo = _calcola();
    if (nuovo == _passo || !mounted) return;
    setState(() => _passo = nuovo);
    _chiedi();
  }

  Future<void> _chiedi() async {
    if (_passo == PassoPermessi.controllo) await widget.chiediControllo();
    if (_passo == PassoPermessi.schermo) await widget.chiediSchermo();
  }

  Future<void> _ripristina() async {
    await widget.ripristina(_passo);
    await _chiedi();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      insetPadding: const EdgeInsets.all(16),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 500),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [_testata(), const SizedBox(height: 16), ..._contenuto()],
          ),
        ),
      ),
    );
  }

  Widget _testata() {
    final numero = _passo == PassoPermessi.controllo
        ? 'Passo 1 di 2'
        : _passo == PassoPermessi.schermo
            ? 'Passo 2 di 2'
            : '';
    return Row(children: [
      Image.asset('assets/icon.png', width: 36, height: 36),
      const SizedBox(width: 12),
      const Expanded(
          child: Text('REMOTO ELETTRIKA',
              style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700))),
      Text(numero, style: const TextStyle(fontSize: 13)),
    ]);
  }

  Widget _titolo(String t) => Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(t,
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700)));

  Widget _testo(String t) => Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Text(t, style: const TextStyle(fontSize: 14, height: 1.4)));

  Widget _principale(String t, VoidCallback azione) => Padding(
        padding: const EdgeInsets.only(top: 6, bottom: 4),
        child: ElevatedButton(
          onPressed: azione,
          style: ElevatedButton.styleFrom(
              backgroundColor: _ambra,
              foregroundColor: _blu,
              minimumSize: const Size.fromHeight(44)),
          child: Text(t,
              style:
                  const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
        ),
      );

  Widget _secondario(String t, VoidCallback azione) => TextButton(
      onPressed: azione, child: Text(t, style: const TextStyle(fontSize: 13)));

  /// Copia della riga da cercare nelle Impostazioni.
  Widget _rigaDaCercare() => Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
            color: const Color(0xFFF4F5F7),
            border: Border.all(color: _ambra, width: 2),
            borderRadius: BorderRadius.circular(10)),
        child: Row(children: [
          Image.asset('assets/icon.png', width: 24, height: 24),
          const SizedBox(width: 10),
          const Expanded(
              child: Text('REMOTO-ELETTRIKA',
                  style: TextStyle(fontSize: 14, color: Colors.black87))),
          Container(
            width: 40,
            height: 22,
            padding: const EdgeInsets.all(2),
            alignment: Alignment.centerRight,
            decoration: BoxDecoration(
                color: const Color(0xFF2F6FED),
                borderRadius: BorderRadius.circular(11)),
            child: const CircleAvatar(radius: 9, backgroundColor: Colors.white),
          ),
        ]),
      );

  List<Widget> _contenuto() {
    switch (_passo) {
      case PassoPermessi.sposta:
        return [
          _titolo('Prima sposta l\'app in Applicazioni'),
          _testo('1. Chiudi questa finestra e premi Cmd + Q.\n'
              '2. Nella finestra da cui hai aperto l\'app, trascina '
              'REMOTO-ELETTRIKA sulla cartella Applicazioni.\n'
              '3. Aprila da Applicazioni.'),
          _principale('Ho capito', widget.chiudi),
        ];
      case PassoPermessi.controllo:
      case PassoPermessi.schermo:
        final controllo = _passo == PassoPermessi.controllo;
        return [
          _titolo(controllo
              ? 'Permetti di usare mouse e tastiera'
              : 'Permetti di vedere lo schermo'),
          _testo('Nella finestra Impostazioni che si è aperta, cerca questa '
              'riga e attiva l\'interruttore:'),
          _rigaDaCercare(),
          _testo(controllo
              ? 'Il Mac può chiederti la password o l\'impronta. Se compare '
                  '«Ignora protezioni di sistema», premilo.'
              : 'Se il Mac chiede «Esci e riapri», premilo: è l\'ultimo passo.'),
          _principale('Apri di nuovo le Impostazioni', _chiedi),
          if (!controllo)
            _secondario('L\'ho attivato: riavvia l\'app', widget.riavvia),
          _secondario('È già attivo ma non va avanti? Ripristina', _ripristina),
          const Divider(height: 20),
          const Text(
              'Continua solo se hai contattato tu l\'assistenza: chi si collega '
              'potrà vedere e usare questo Mac.',
              style: TextStyle(fontSize: 12, height: 1.35)),
          Wrap(alignment: WrapAlignment.end, children: [
            _secondario('Mi serve solo per controllare altri', widget.nonServe),
            _secondario('Più tardi', widget.chiudi),
          ]),
        ];
      case PassoPermessi.fatto:
        return [
          const Icon(Icons.check_circle, color: _verde, size: 52),
          const SizedBox(height: 10),
          _titolo('Tutto pronto'),
          _testo('Ora comunica all\'assistenza il tuo ID e la password che '
              'vedi nella finestra principale.'),
          _principale('Continua', widget.chiudi),
        ];
    }
  }
}
