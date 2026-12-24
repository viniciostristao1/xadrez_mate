import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'widgets/rota_suave.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'data/aberturas_db.dart';
import 'data/defesa_db.dart';
import 'data/puzzle_db.dart';
import 'data/tatica_db.dart';
import 'engine/chess.dart';
import 'models/puzzle.dart';
import 'models/tatica_puzzle.dart';
import 'screens/aberturas_home_screen.dart';
import 'screens/defesa_home_screen.dart';
import 'screens/equacao_aprender_screen.dart';
import 'screens/equacao_jogo_screen.dart';
import 'screens/equacao_mao_screen.dart';
import 'screens/go_home_screen.dart';
import 'screens/home_screen.dart';
import 'screens/jogar_home_screen.dart';
import 'screens/jogo_screen.dart';
import 'screens/mates_home_screen.dart';
import 'screens/puzzle_screen.dart';
import 'screens/regras_screen.dart';
import 'screens/tatica_home_screen.dart';
import 'screens/tatica_screen.dart';
import 'screens/trilha_home_screen.dart';
import 'services/board_service.dart';
import 'services/feedback_service.dart';
import 'services/i18n.dart';
import 'services/rating_service.dart';
import 'services/theme_service.dart';
import 'theme/app_colors.dart';
import 'theme/app_theme.dart';
import 'theme/board_style.dart';
import 'widgets/piece_icon.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const MateflowApp());
}

class MateflowApp extends StatefulWidget {
  const MateflowApp({super.key});

  @override
  State<MateflowApp> createState() => _MateflowAppState();
}

class _MateflowAppState extends State<MateflowApp> {
  // O context deste State fica ACIMA do Navigator (criado pelo MaterialApp);
  // por isso a navegação usa o navigatorKey, nunca Navigator.of(context).
  final GlobalKey<NavigatorState> _navKey = GlobalKey<NavigatorState>();
  PieceStyle _pieceStyle = PieceStyle.merida;

  /// Logo escolhido na home: o app abre no último jogo usado.
  int _jogo = 0;
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    _bootstrap();
  }

  Future<void> _bootstrap() async {
    FeedbackService.instance.tocarSom = (nome) async {
      final p = AudioPlayer();
      await p.setReleaseMode(ReleaseMode.release);
      p.onPlayerComplete.listen((_) => p.dispose());
      await p.play(AssetSource('sons/$nome.wav'), volume: 0.7);
    };
    try {
      final prefs = await SharedPreferences.getInstance();
      final saved = prefs.getString('piece_style');
      if (saved != null) {
        _pieceStyle = PieceStyle.values.firstWhere(
          (s) => s.name == saved,
          orElse: () => PieceStyle.merida,
        );
      }
      _jogo = prefs.getInt('home_jogo') ?? 0;
      // Cada load é independente: se um falhar, o app abre mesmo assim
      // (bancos vazios) em vez de ficar preso na tela de carregamento.
      final loads = [
        () => RatingService.instance.load(),
        () => I18n.instance.load(),
        () => ThemeService.instance.load(),
        () => BoardService.instance.load(),
        () => FeedbackService.instance.load(),
        () => PuzzleDb.instance.load(),
        () => TaticaDb.instance.load(),
        () => DefesaDb.instance.load(),
        () => AberturasDb.instance.load(),
      ];
      await Future.wait(loads.map((f) async {
        try {
          await f();
        } catch (e, st) {
          debugPrint('ERRO ao carregar: $e\n$st');
        }
      }));
    } catch (e, st) {
      debugPrint('ERRO no bootstrap: $e\n$st');
    }
    if (!mounted) return;
    setState(() => _ready = true);
  }

  Future<void> _changeStyle(PieceStyle style) async {
    setState(() => _pieceStyle = style);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('piece_style', style.name);
  }

  Future<void> _trocarJogo(int jogo) async {
    _jogo = jogo;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('home_jogo', jogo);
  }

  // ------------------------------------------------------------------
  // Navegação
  // ------------------------------------------------------------------

  void _abrirJogar() {
    _navKey.currentState!.push(rotaSuave(
      builder: (_) => JogarHomeScreen(
        onStart: _startJogo,
        onStartDoisJogadores: _startJogo2P,
        onRetomar: _retomarJogo,
      ),
    ));
  }

  /// Casinha da partida: fecha tudo e volta à tela inicial do app.
  void _irParaInicio() =>
      _navKey.currentState!.popUntil((route) => route.isFirst);

  /// Retoma a partida salva (contra o rival ou dois jogadores).
  Future<void> _retomarJogo(Map<String, dynamic> m) {
    final doisJog = m['modo'] == ModoJogo.doisJogadores.name;
    return _navKey.currentState!.push(rotaSuave(
      builder: (_) => JogoScreen(
        pieceStyle: _pieceStyle,
        level: (m['level'] as num?)?.toInt() ?? 1,
        userColor:
            m['cor'] == 'black' ? ChessColor.black : ChessColor.white,
        modo: doisJog ? ModoJogo.doisJogadores : ModoJogo.contraRival,
        orientacao: m['orientacao'] == OrientacaoPecas.viradas.name
            ? OrientacaoPecas.viradas
            : OrientacaoPecas.comoEsta,
        tabuleiroGrande: m['grande'] == true,
        retomar: m,
        onExit: () => _navKey.currentState!.pop(),
        onHome: _irParaInicio,
        onConfig: doisJog ? null : _abrirConfig,
      ),
    ));
  }

  Future<void> _startJogo(int level, ChessColor cor) {
    return _navKey.currentState!.push(rotaSuave(
      builder: (_) => JogoScreen(
        pieceStyle: _pieceStyle,
        level: level,
        userColor: cor,
        onExit: () => _navKey.currentState!.pop(),
        onHome: _irParaInicio,
        onConfig: _abrirConfig,
      ),
    ));
  }

  Future<void> _startJogo2P(OrientacaoPecas orientacao, bool tabuleiroGrande) {
    return _navKey.currentState!.push(rotaSuave(
      builder: (_) => JogoScreen(
        pieceStyle: _pieceStyle,
        level: 1,
        userColor: ChessColor.white,
        modo: ModoJogo.doisJogadores,
        orientacao: orientacao,
        tabuleiroGrande: tabuleiroGrande,
        onExit: () => _navKey.currentState!.pop(),
        onHome: _irParaInicio,
      ),
    ));
  }

  void _abrirMates() {
    _navKey.currentState!.push(rotaSuave(
      builder: (_) => MatesHomeScreen(
        onDbLoaded: () async {},
        onStartPuzzle: _startPuzzle,
        onStartSurpresa: _startSurpresa,
      ),
    ));
  }

  void _abrirTatica() {
    _navKey.currentState!.push(rotaSuave(
      builder: (_) => TaticaHomeScreen(
        onDbLoaded: () async {},
        onStartTatica: _startTatica,
      ),
    ));
  }

  void _abrirDefesa() {
    _navKey.currentState!.push(rotaSuave(
      builder: (_) => DefesaHomeScreen(
        onDbLoaded: () async {},
        onStartDefesa: _startDefesa,
      ),
    ));
  }

  void _abrirAberturas() {
    _navKey.currentState!.push(rotaSuave(builder: (_) => const AberturasHomeScreen()));
  }

  /// Atalhos do seletor Go da home: [aprender] pula para as lições ou para o
  /// jogo.
  void _abrirGo({required bool aprender}) {
    _navKey.currentState!.push(
      rotaSuave(builder: (_) => GoHomeScreen(aprender: aprender)),
    );
  }

  void _abrirConfig() {
    showModalBottomSheet<void>(
      context: _navKey.currentContext!,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 28),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                S.configuracoes,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppColors.text,
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 18),
              Text(
                S.tema,
                style: TextStyle(
                  color: AppColors.dim,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              ValueListenableBuilder<int>(
                valueListenable: ThemeService.instance.notifier,
                builder: (context, _, _) {
                  return Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceAlt,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<AppPalette>(
                        value: ThemeService.instance.palette,
                        isExpanded: true,
                        borderRadius: BorderRadius.circular(12),
                        dropdownColor: AppColors.surfaceAlt,
                        icon: Icon(
                          Icons.keyboard_arrow_down,
                          color: AppColors.dim,
                        ),
                        items: [
                          for (final p in AppPalette.all)
                            DropdownMenuItem(
                              value: p,
                              child: Row(
                                children: [
                                  _TemaSwatch(palette: p),
                                  const SizedBox(width: 12),
                                  Text(
                                    p.nome,
                                    style: TextStyle(
                                      color: AppColors.text,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 14,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                        onChanged: (p) {
                          if (p != null) {
                            ThemeService.instance.setPalette(p);
                          }
                        },
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 18),
              Text(
                S.tabuleiro,
                style: TextStyle(
                  color: AppColors.dim,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              ValueListenableBuilder<int>(
                valueListenable: BoardService.instance.notifier,
                builder: (context, _, _) {
                  return Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceAlt,
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: DropdownButtonHideUnderline(
                      child: DropdownButton<BoardStyle>(
                        value: BoardService.instance.style,
                        isExpanded: true,
                        borderRadius: BorderRadius.circular(12),
                        dropdownColor: AppColors.surfaceAlt,
                        icon: Icon(
                          Icons.keyboard_arrow_down,
                          color: AppColors.dim,
                        ),
                        items: [
                          for (final b in BoardStyle.all)
                            DropdownMenuItem(
                              value: b,
                              child: Row(
                                children: [
                                  _TabuleiroSwatch(style: b),
                                  const SizedBox(width: 12),
                                  Text(
                                    b.nome,
                                    style: TextStyle(
                                      color: AppColors.text,
                                      fontWeight: FontWeight.w700,
                                      fontSize: 14,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                        onChanged: (b) {
                          if (b != null) {
                            BoardService.instance.setStyle(b);
                          }
                        },
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 18),
              Text(
                S.idioma,
                style: TextStyle(
                  color: AppColors.dim,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 6),
              ValueListenableBuilder<int>(
                valueListenable: I18n.instance.notifier,
                builder: (context, _, _) {
                  return Row(
                    children: [
                      for (final (id, label) in const [
                        (Idioma.pt, 'Português'),
                        (Idioma.en, 'English'),
                        (Idioma.es, 'Español'),
                      ]) ...[
                        Expanded(
                          child: GestureDetector(
                            onTap: () => I18n.instance.setIdioma(id),
                            child: Container(
                              padding:
                                  const EdgeInsets.symmetric(vertical: 10),
                              decoration: BoxDecoration(
                                color: I18n.instance.idioma == id
                                    ? AppColors.accent
                                    : AppColors.surfaceAlt,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(
                                  color: I18n.instance.idioma == id
                                      ? AppColors.accent
                                      : AppColors.border,
                                ),
                              ),
                              child: Text(
                                label,
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: I18n.instance.idioma == id
                                      ? AppColors.onAccent
                                      : AppColors.text,
                                  fontWeight: FontWeight.w800,
                                  fontSize: 13,
                                ),
                              ),
                            ),
                          ),
                        ),
                        if (id != Idioma.es) const SizedBox(width: 8),
                      ],
                    ],
                  );
                },
              ),
              const SizedBox(height: 18),
              Text(
                S.efeitos,
                style: TextStyle(
                  color: AppColors.dim,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
              ValueListenableBuilder<bool>(
                valueListenable: FeedbackService.instance.vibracao,
                builder: (context, v, _) => SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  title: Text(S.vibracao,
                      style: TextStyle(
                          color: AppColors.text,
                          fontWeight: FontWeight.w700,
                          fontSize: 14)),
                  value: v,
                  onChanged: FeedbackService.instance.setVibracao,
                ),
              ),
              ValueListenableBuilder<bool>(
                valueListenable: FeedbackService.instance.som,
                builder: (context, v, _) => SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  title: Text(S.sons,
                      style: TextStyle(
                          color: AppColors.text,
                          fontWeight: FontWeight.w700,
                          fontSize: 14)),
                  value: v,
                  onChanged: FeedbackService.instance.setSom,
                ),
              ),
              const SizedBox(height: 18),
              Text(
                S.layoutPecas,
                style: TextStyle(
                  color: AppColors.dim,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  for (final style in PieceStyle.values)
                    _StyleOption(
                      style: style,
                      selected: _pieceStyle == style,
                      onTap: () => _changeStyle(style),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ------------------------------------------------------------------
  // Filas
  // ------------------------------------------------------------------

  void _startPuzzle(int mate, int level) {
    final puzzles = PuzzleDb.instance.puzzlesForLevel(mate, level);
    if (puzzles.isEmpty) return;
    _startFila(puzzles, surpresa: false);
  }

  void _startSurpresa(int level) {
    final puzzles = [
      ...PuzzleDb.instance.puzzlesForLevel(2, level),
      ...PuzzleDb.instance.puzzlesForLevel(3, level),
    ];
    if (puzzles.isEmpty) return;
    _startFila(puzzles, surpresa: true);
  }

  void _startFila(List<Puzzle> puzzles, {required bool surpresa}) {
    _navKey.currentState!.push(rotaSuave(
      builder: (_) => _FilaMates(
        puzzles: List.of(puzzles)..shuffle(),
        surpresa: surpresa,
        pieceStyle: _pieceStyle,
      ),
    ));
  }

  void _startTatica(String tema, int level) {
    final puzzles = TaticaDb.instance.forTemaLevel(tema, level);
    if (puzzles.isEmpty) return;
    _navKey.currentState!.push(rotaSuave(
      builder: (_) => _FilaTatica(
        puzzles: List.of(puzzles)..shuffle(),
        pieceStyle: _pieceStyle,
      ),
    ));
  }

  void _startDefesa(String tema, int level) {
    final puzzles = DefesaDb.instance.forTemaLevel(tema, level);
    if (puzzles.isEmpty) return;
    _navKey.currentState!.push(rotaSuave(
      builder: (_) => _FilaTatica(
        puzzles: List.of(puzzles)..shuffle(),
        pieceStyle: _pieceStyle,
        successMessage: S.boaDefesa,
      ),
    ));
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Listenable.merge(
        [
          I18n.instance.notifier,
          ThemeService.instance.notifier,
          BoardService.instance.notifier,
        ],
      ),
      builder: (context, _) {
        return MaterialApp(
          title: 'Mateflow',
          debugShowCheckedModeBanner: false,
          navigatorKey: _navKey,
          theme: AppTheme.atual,
          home: _ready
              ? HomeScreen(
                  jogoInicial: _jogo,
                  onTrocarJogo: _trocarJogo,
                  onJogar: _abrirJogar,
                  onMates: _abrirMates,
                  onTatica: _abrirTatica,
                  onDefesa: _abrirDefesa,
                  onAberturas: _abrirAberturas,
                  onGoAprender: () => _abrirGo(aprender: true),
                  onGoJogar: () => _abrirGo(aprender: false),
                  onEqAprender: () => _navKey.currentState!.push(rotaSuave(
                      builder: (_) => const EquacaoAprenderScreen())),
                  onEqJogar: () => _navKey.currentState!.push(rotaSuave(
                      builder: (_) => const EquacaoJogoScreen())),
                  onEqMao: () => _navKey.currentState!.push(rotaSuave(
                      builder: (_) => const EquacaoMaoScreen())),
                  onEqRegras: () => _navKey.currentState!.push(rotaSuave(
                      builder: (_) => const RegrasScreen(
                          arquivo: 'assets/equacao_regras.md'))),
                  onTrJogar: () => _navKey.currentState!.push(rotaSuave(
                      builder: (_) => const TrilhaJogarScreen())),
                  onTrTutorial: () =>
                      _navKey.currentState!.push(rotaTutorialTrilha()),
                  onTrAprender: () => _navKey.currentState!.push(rotaSuave(
                      builder: (_) => const TrilhaLicoesScreen())),
                  onTrRegras: () => _navKey.currentState!.push(rotaSuave(
                      builder: (_) => const RegrasScreen(
                          arquivo: 'assets/trilha_regras.md'))),
                  onConfig: _abrirConfig,
                )
              : const Scaffold(
                  body: Center(child: CircularProgressIndicator()),
                ),
        );
      },
    );
  }
}

/// Fila de mates: UMA rota que troca o problema por índice (ValueKey
/// recria o PuzzleScreen). O State da fila permanece montado — os botões
/// próximo (onNext) e voltar (onExit) funcionam sempre.
class _FilaMates extends StatefulWidget {
  final List<Puzzle> puzzles;
  final bool surpresa;
  final PieceStyle pieceStyle;

  const _FilaMates({
    required this.puzzles,
    required this.surpresa,
    required this.pieceStyle,
  });

  @override
  State<_FilaMates> createState() => _FilaMatesState();
}

class _FilaMatesState extends State<_FilaMates> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final puzzle = widget.puzzles[_index];
    return PuzzleScreen(
      key: ValueKey('mate-${puzzle.id}-$_index'),
      puzzle: puzzle,
      pieceStyle: widget.pieceStyle,
      onPieceStyleChanged: (_) {},
      onNext: () =>
          setState(() => _index = (_index + 1) % widget.puzzles.length),
      onExit: () => Navigator.of(context).pop(),
      surpresa: widget.surpresa,
    );
  }
}

/// Fila de tática (mesma mecânica).
class _FilaTatica extends StatefulWidget {
  final List<TaticaPuzzle> puzzles;
  final PieceStyle pieceStyle;
  final String successMessage;

  const _FilaTatica({
    required this.puzzles,
    required this.pieceStyle,
    this.successMessage = '',
  });

  @override
  State<_FilaTatica> createState() => _FilaTaticaState();
}

class _FilaTaticaState extends State<_FilaTatica> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final puzzle = widget.puzzles[_index];
    return TaticaScreen(
      key: ValueKey('tatica-${puzzle.id}-$_index'),
      puzzle: puzzle,
      pieceStyle: widget.pieceStyle,
      successMessage: widget.successMessage,
      onNext: () =>
          setState(() => _index = (_index + 1) % widget.puzzles.length),
      onExit: () => Navigator.of(context).pop(),
    );
  }
}

class _StyleOption extends StatelessWidget {
  final PieceStyle style;
  final bool selected;
  final VoidCallback onTap;
  const _StyleOption({
    required this.style,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        children: [
          Container(
            width: 76,
            height: 66,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.darkSquare,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: selected ? AppColors.accent : AppColors.border,
                width: selected ? 2.5 : 1.2,
              ),
            ),
            child: PieceIcon(
              piece: const Piece(PieceType.knight, ChessColor.white),
              style: style,
              size: 46,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            style.label,
            style: TextStyle(
              color: selected ? AppColors.accent : AppColors.dim,
              fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
              fontSize: 12.5,
            ),
          ),
        ],
      ),
    );
  }
}

/// Amostra do tema no seletor: fundo da paleta + um ponto na cor de destaque.
class _TemaSwatch extends StatelessWidget {
  final AppPalette palette;
  const _TemaSwatch({required this.palette});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 30,
      height: 22,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: palette.background,
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: palette.border),
      ),
      child: Container(
        width: 12,
        height: 12,
        decoration: BoxDecoration(
          color: palette.accent,
          shape: BoxShape.circle,
        ),
      ),
    );
  }
}

/// Amostra do tabuleiro no seletor: mini-tabuleiro 2×2 com as casas do estilo
/// (estilos sem cor própria caem nas cores da paleta ativa).
class _TabuleiroSwatch extends StatelessWidget {
  final BoardStyle style;
  const _TabuleiroSwatch({required this.style});

  @override
  Widget build(BuildContext context) {
    final light = style.lightSquare ?? AppColors.active.lightSquare;
    final dark = style.darkSquare ?? AppColors.active.darkSquare;
    return Container(
      width: 30,
      height: 22,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: AppColors.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          for (var row = 0; row < 2; row++)
            Expanded(
              child: Row(
                children: [
                  for (var col = 0; col < 2; col++)
                    Expanded(
                      child: Container(
                        color: (row + col).isOdd ? dark : light,
                      ),
                    ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
