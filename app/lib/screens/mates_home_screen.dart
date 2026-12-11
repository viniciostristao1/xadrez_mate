import 'package:flutter/material.dart';

import '../data/puzzle_db.dart';
import '../services/i18n.dart';
import '../services/rating_service.dart';
import '../theme/app_colors.dart';
import '../widgets/rating_chart.dart';
import '../widgets/tema_nivel_screen.dart';

/// Página de MATES em formato de **perguntas, uma por vez**, com animação
/// (componente `widgets/tema_nivel_screen.dart`, o mesmo de Tática e Defesa):
///
///   1. Qual mate? → Mate em 1 | Mate em 2 | Mate em 3 | Mate aleatório
///   2. Qual a dificuldade? → Fácil | Médio | Difícil — **escolher inicia**.
///
/// O rating e a evolução do rating ficam abaixo, sempre visíveis.
class MatesHomeScreen extends StatelessWidget {
  final Future<void> Function() onDbLoaded;
  final void Function(int mate, int level) onStartPuzzle;
  final void Function(int level) onStartSurpresa;

  const MatesHomeScreen({
    super.key,
    required this.onDbLoaded,
    required this.onStartPuzzle,
    required this.onStartSurpresa,
  });

  /// Id do "Mate aleatório" (surpresa) entre os itens.
  static const _aleatorio = 'aleatorio';

  /// Legenda de UMA linha por tipo (em tela de 360 px cabem os 4 cartões).
  static String _subtitulo(String id) => switch (id) {
        '1' => I18n.t({
            Idioma.pt: 'Um único lance',
            Idioma.en: 'A single move',
            Idioma.es: 'Una sola jugada',
          }),
        '2' => I18n.t({
            Idioma.pt: 'Lance, resposta e mate',
            Idioma.en: 'Move, reply and mate',
            Idioma.es: 'Jugada, respuesta y mate',
          }),
        '3' => I18n.t({
            Idioma.pt: 'Três lances até o mate',
            Idioma.en: 'Three moves to mate',
            Idioma.es: 'Tres jugadas hasta el mate',
          }),
        _ => I18n.t({
            Idioma.pt: 'Surpresa · pontos bônus',
            Idioma.en: 'Surprise · bonus points',
            Idioma.es: 'Sorpresa · puntos extra',
          }),
      };

  @override
  Widget build(BuildContext context) {
    final db = PuzzleDb.instance;
    return TemaNivelScreen(
      titulo: () => S.mates,
      perguntaTema: () => S.perguntaTipoMate,
      onDbLoaded: onDbLoaded,
      legenda: () {
        final n = db.countFor(1) + db.countFor(2) + db.countFor(3);
        return '$n ${S.problemas(n)}';
      },
      itens: () => [
        for (final n in const [1, 2, 3])
          TemaNivelItem(
            id: '$n',
            titulo: S.mateEm(n),
            subtitulo: _subtitulo('$n'),
            icone: switch (n) {
              1 => Icons.looks_one_outlined,
              2 => Icons.looks_two_outlined,
              _ => Icons.looks_3_outlined,
            },
            cor: n == 3 ? AppColors.danger : AppColors.accent,
            contagem: (level) => db.countForLevel(n, level),
          ),
        TemaNivelItem(
          id: _aleatorio,
          titulo: S.mateAleatorio,
          subtitulo: _subtitulo(_aleatorio),
          icone: Icons.shuffle,
          cor: AppColors.accent,
          contagem: (level) =>
              db.countForLevel(2, level) + db.countForLevel(3, level),
        ),
      ],
      onStart: (item, level) {
        if (item.id == _aleatorio) {
          onStartSurpresa(level);
        } else {
          onStartPuzzle(int.parse(item.id), level);
        }
      },
      // Rating e evolução ficam sempre abaixo das perguntas.
      rodape: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const _RatingChip(),
          const SizedBox(height: 8),
          _EvolutionCard(),
        ],
      ),
    );
  }
}

/// Selo com o rating atual e a faixa (ex.: "1146 · Aprendiz").
class _RatingChip extends StatelessWidget {
  const _RatingChip();

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: RatingService.instance.notifier,
      builder: (context, _, _) {
        final r = RatingService.instance.rating;
        return Center(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 5),
            decoration: BoxDecoration(
              color: AppColors.surfaceAlt,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.border),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.emoji_events_outlined,
                    size: 15, color: AppColors.accent),
                const SizedBox(width: 6),
                TweenAnimationBuilder<double>(
                  tween: Tween<double>(end: r.roundToDouble()),
                  duration: const Duration(milliseconds: 800),
                  curve: Curves.easeOutCubic,
                  builder: (context, v, _) => Text(
                    '${v.round()}',
                    style: TextStyle(
                      color: AppColors.text,
                      fontWeight: FontWeight.w900,
                      fontSize: 15,
                      fontFeatures: [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  '· ${RatingService.faixa(r)}',
                  style: TextStyle(color: AppColors.dim, fontSize: 12),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _EvolutionCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: RatingService.instance.notifier,
      builder: (context, _, _) {
        final historico = RatingService.instance.historico;
        return Card(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.show_chart,
                    size: 18,
                    color: AppColors.accent,
                  ),
                  const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        S.evolucaoRating,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: AppColors.text,
                          fontWeight: FontWeight.w800,
                          fontSize: 15.5,
                        ),
                      ),
                    ),
                    if (historico.isNotEmpty)
                      Text(
                        '${RatingService.instance.resolvidos} ${S.resolvidos}',
                        style: TextStyle(
                          color: AppColors.faint,
                          fontSize: 12,
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 12),
                RatingChart(pontos: historico),
              ],
            ),
          ),
        );
      },
    );
  }
}
