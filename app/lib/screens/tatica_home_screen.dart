import 'package:flutter/material.dart';

import '../data/tatica_db.dart';
import '../services/i18n.dart';
import '../theme/app_colors.dart';
import '../widgets/tema_nivel_screen.dart';

/// Página de TÁTICA em **perguntas, uma por vez**, animadas:
/// qual tema (Espeto, Descoberta, Sacrifício) → dificuldade (escolher inicia).
class TaticaHomeScreen extends StatelessWidget {
  final Future<void> Function() onDbLoaded;
  final void Function(String tema, int level) onStartTatica;

  const TaticaHomeScreen({
    super.key,
    required this.onDbLoaded,
    required this.onStartTatica,
  });

  @override
  Widget build(BuildContext context) {
    final db = TaticaDb.instance;
    TemaNivelItem item(String id, String emoji, String titulo, String sub) =>
        TemaNivelItem(
          id: id,
          titulo: titulo,
          subtitulo: sub,
          emoji: emoji,
          cor: AppColors.accent,
          contagem: (level) => db.countTemaLevel(id, level),
        );
    return TemaNivelScreen(
      titulo: () => S.tatica,
      perguntaTema: () => S.perguntaTemaTatica,
      onDbLoaded: onDbLoaded,
      legenda: () => S.taticaSub,
      itens: () => [
        item('espeto', '♟', S.espeto, S.espetoSub),
        item('descoberta', '⚔', S.descoberta, S.descobertaSub),
        item('sacrificio', '💥', S.sacrificio, S.sacrificioSub),
      ],
      onStart: (tema, level) => onStartTatica(tema.id, level),
    );
  }
}
