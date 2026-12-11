import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Tipos de evento do tabuleiro que geram vibração (e som, se ligado).
enum EventoLance { lance, captura, xeque, mate, acerto, erro }

/// Feedback tátil (sempre) e sonoro (opcional, desligado por padrão).
///
/// O som é tocado por um gancho (`tocarSom`) que o `main` liga ao pacote de
/// áudio; nos testes o gancho fica nulo e nada acontece.
class FeedbackService {
  static final FeedbackService instance = FeedbackService._();
  FeedbackService._();

  static const _chaveSom = 'som_ligado';
  static const _chaveVibra = 'vibracao_ligada';

  final ValueNotifier<bool> som = ValueNotifier(false);
  final ValueNotifier<bool> vibracao = ValueNotifier(true);

  /// Ligado pelo app; recebe o nome do arquivo (sem extensão).
  Future<void> Function(String nome)? tocarSom;

  Future<void> load() async {
    final prefs = await SharedPreferences.getInstance();
    som.value = prefs.getBool(_chaveSom) ?? false;
    vibracao.value = prefs.getBool(_chaveVibra) ?? true;
  }

  Future<void> setSom(bool v) async {
    som.value = v;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_chaveSom, v);
  }

  Future<void> setVibracao(bool v) async {
    vibracao.value = v;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_chaveVibra, v);
  }

  void evento(EventoLance e) {
    try {
      if (vibracao.value) {
        switch (e) {
          case EventoLance.lance:
            HapticFeedback.selectionClick();
          case EventoLance.captura:
          case EventoLance.acerto:
            HapticFeedback.mediumImpact();
          case EventoLance.xeque:
          case EventoLance.erro:
            HapticFeedback.heavyImpact();
          case EventoLance.mate:
            HapticFeedback.vibrate();
        }
      }
      if (som.value && tocarSom != null) {
        tocarSom!(e.name).catchError((_) {});
      }
    } catch (_) {
      // sem plugin (testes) ou sem permissão: ignora
    }
  }
}
