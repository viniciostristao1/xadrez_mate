import 'package:flutter/material.dart';

import '../data/puzzle_db.dart';
import '../services/i18n.dart';
import '../services/rating_service.dart';
import '../theme/app_colors.dart';
import '../widgets/perguntas_animadas.dart';
import '../widgets/rating_chart.dart';

/// Página de MATES em formato de **perguntas, uma por vez**, com animação
/// (mesmos componentes da tela Jogar, em `widgets/perguntas_animadas.dart`):
///
///   1. Qual mate? → Mate em 1 | Mate em 2 | Mate em 3 | Mate aleatório
///   2. Qual a dificuldade? → Fácil | Médio | Difícil — **escolher inicia**.
///
/// O rating e a evolução do rating ficam abaixo, sempre visíveis.
class MatesHomeScreen extends StatefulWidget {
  final Future<void> Function() onDbLoaded;
  final void Function(int mate, int level) onStartPuzzle;
  final void Function(int level) onStartSurpresa;

  const MatesHomeScreen({
    super.key,
    required this.onDbLoaded,
    required this.onStartPuzzle,
    required this.onStartSurpresa,
  });

  @override
  State<MatesHomeScreen> createState() => _MatesHomeScreenState();
}

class _MatesHomeScreenState extends State<MatesHomeScreen>
    with SingleTickerProviderStateMixin, PerguntasComPulso<MatesHomeScreen> {
  /// Código do "Mate aleatório" (surpresa) no lugar do número do mate.
  static const _aleatorio = 0;

  bool _loading = true;
  int _puzzles = 0;

  /// Tipo escolhido na 1ª pergunta: 1, 2, 3 ou [_aleatorio].
  int _tipo = 1;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    await widget.onDbLoaded();
    if (!mounted) return;
    setState(() {
      _loading = false;
      _puzzles = PuzzleDb.instance.countFor(1) +
          PuzzleDb.instance.countFor(2) +
          PuzzleDb.instance.countFor(3);
    });
  }

  /// Quantos problemas existem para o [tipo] no nível [level] (1..3).
  int _contagem(int tipo, int level) {
    final db = PuzzleDb.instance;
    return tipo == _aleatorio
        ? db.countForLevel(2, level) + db.countForLevel(3, level)
        : db.countForLevel(tipo, level);
  }

  String _nomeDoTipo(int tipo) =>
      tipo == _aleatorio ? S.mateAleatorio : S.mateEm(tipo);

  void _iniciar(int level) {
    if (_tipo == _aleatorio) {
      widget.onStartSurpresa(level);
    } else {
      widget.onStartPuzzle(_tipo, level);
    }
    // Ao voltar do problema, recomeça as perguntas do zero.
    irPara(0);
  }

  /// Legenda de UMA linha por tipo (em tela de 360 px cabem os 4 cartões).
  static String _subtitulo(int tipo) => switch (tipo) {
        1 => I18n.t({
            Idioma.pt: 'Um único lance',
            Idioma.en: 'A single move',
            Idioma.es: 'Una sola jugada',
          }),
        2 => I18n.t({
            Idioma.pt: 'Lance, resposta e mate',
            Idioma.en: 'Move, reply and mate',
            Idioma.es: 'Jugada, respuesta y mate',
          }),
        3 => I18n.t({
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
    return PopScope(
      canPop: passo == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) voltarPasso();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(S.mates),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: voltarPasso,
          ),
        ),
        body: SafeArea(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(20, 4, 20, 14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      ProgressoPerguntas(passo: passo, total: 2),
                      const SizedBox(height: 10),
                      FichasResumo(
                        fichas: [if (passo >= 1) _nomeDoTipo(_tipo)],
                      ),
                      Text(
                        '$_puzzles ${S.problemas(_puzzles)}',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                            color: AppColors.dim, fontSize: 12, height: 1.2),
                      ),
                      TrocaDePergunta(
                        chave: passo,
                        child: _perguntaAtual(),
                      ),
                      const SizedBox(height: 22),
                      // Rating e evolução ficam sempre abaixo das perguntas.
                      const _RatingChip(),
                      const SizedBox(height: 8),
                      _EvolutionCard(),
                    ],
                  ),
                ),
        ),
      ),
    );
  }

  Widget _perguntaAtual() {
    if (passo == 0) {
      const tipos = [1, 2, 3, _aleatorio];
      return PerguntaAnimada(
        icone: Icons.extension_outlined,
        titulo: S.perguntaTipoMate,
        filhos: [
          for (var i = 0; i < tipos.length; i++)
            OpcaoNivel(
              icone: switch (tipos[i]) {
                1 => Icons.looks_one_outlined,
                2 => Icons.looks_two_outlined,
                3 => Icons.looks_3_outlined,
                _ => Icons.shuffle,
              },
              titulo: _nomeDoTipo(tipos[i]),
              subtitulo: _subtitulo(tipos[i]),
              cor: tipos[i] == 3 ? AppColors.danger : AppColors.accent,
              pulsando: escolhido == i,
              esmaecida: escolhido != null && escolhido != i,
              onTap: () => escolher(i, () {
                _tipo = tipos[i];
                irPara(1);
              }),
            ),
        ],
      );
    }
    final niveis = [
      (S.facil, Icons.sentiment_satisfied_alt, AppColors.ok),
      (S.medio, Icons.balance, AppColors.accent),
      (S.dificil, Icons.local_fire_department_outlined, AppColors.danger),
    ];
    return PerguntaAnimada(
      icone: Icons.bolt,
      titulo: S.perguntaDificuldade,
      filhos: [
        for (var i = 0; i < niveis.length; i++)
          OpcaoNivel(
            icone: niveis[i].$2,
            titulo: niveis[i].$1,
            subtitulo: '${_contagem(_tipo, i + 1)} '
                '${S.problemas(_contagem(_tipo, i + 1))}',
            cor: niveis[i].$3,
            pulsando: escolhido == i,
            esmaecida: escolhido != null && escolhido != i,
            onTap: () => escolher(i, () => _iniciar(i + 1)),
          ),
      ],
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
                Text(
                  '${r.round()}',
                  style: TextStyle(
                    color: AppColors.text,
                    fontWeight: FontWeight.w900,
                    fontSize: 15,
                    fontFeatures: [FontFeature.tabularFigures()],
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
