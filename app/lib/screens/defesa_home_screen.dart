import 'package:flutter/material.dart';

import '../data/defesa_db.dart';
import '../services/i18n.dart';
import '../theme/app_colors.dart';
import '../widgets/tema_nivel_screen.dart';

/// Página de DEFESA em **perguntas, uma por vez**, animadas: qual situação
/// (Defender contra mate, Salvar peça, Contra-ataque, Neutralizar ameaça,
/// Defesa precisa) → dificuldade (escolher inicia).
class DefesaHomeScreen extends StatelessWidget {
  final Future<void> Function() onDbLoaded;
  final void Function(String tema, int level) onStartDefesa;

  const DefesaHomeScreen({
    super.key,
    required this.onDbLoaded,
    required this.onStartDefesa,
  });

  @override
  Widget build(BuildContext context) {
    final db = DefesaDb.instance;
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
      titulo: () => S.defesa,
      perguntaTema: () => S.perguntaTemaDefesa,
      onDbLoaded: onDbLoaded,
      legenda: () => S.defesaSub,
      itens: () => [
        item('defenderMate', '🛡', S.defenderMate, S.defenderMateSub),
        item('salvarPeca', '💎', S.salvarPeca, S.salvarPecaSub),
        item('contraAtaque', '⚡', S.contraAtaque, S.contraAtaqueSub),
        item('neutralizar', '🧯', S.neutralizar, S.neutralizarSub),
        item('defesaPrecisa', '🎯', S.defesaPrecisa, S.defesaPrecisaSub),
      ],
      onStart: (tema, level) => onStartDefesa(tema.id, level),
    );
  }
}
