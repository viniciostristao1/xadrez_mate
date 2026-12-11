import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../engine/chess.dart';
import '../services/feedback_service.dart';
import '../theme/app_colors.dart';
import 'celebracao.dart';
import 'piece_icon.dart';

/// Tabuleiro interativo.
///
/// Orientação: o lado `bottomColor` fica embaixo. O pai controla seleção e
/// destaques; o board só desenha e reporta toques (onSquareTap).
///
/// Animações: a peça desliza da origem ao destino (comparando uma foto das
/// peças com a posição nova, pois o pai muda o `Board` no lugar), a peça
/// capturada encolhe e some, a selecionada sobe, os pontos de lance legal
/// surgem em cascata e o rei em xeque pulsa.
class ChessBoard extends StatefulWidget {
  final Board board;
  final ChessColor bottomColor;
  final int? selected;
  final Set<int> legalTargets;
  final int? lastFrom;
  final int? lastTo;
  final PieceStyle pieceStyle;
  final void Function(int square) onSquareTap;

  /// Dica ativa: casa de origem e destino do lance correto (destaque).
  final int? hintFrom;
  final int? hintTo;

  final bool showCoordinates;

  /// Quando true, as peças PRETAS são desenhadas giradas 180° (modo 2P).
  final bool virarPretas;

  /// Quando true, sem borda/sombra/cantos arredondados (modo 2P grande).
  final bool semMoldura;

  /// Quando vira true: anel de acerto na última casa e confete.
  final bool celebrar;

  /// Quando false, não vibra nem toca som nos lances (ex.: miniaturas).
  final bool feedback;

  const ChessBoard({
    super.key,
    required this.board,
    required this.bottomColor,
    required this.selected,
    required this.legalTargets,
    required this.lastFrom,
    required this.lastTo,
    required this.pieceStyle,
    required this.onSquareTap,
    this.hintFrom,
    this.hintTo,
    this.showCoordinates = false,
    this.virarPretas = false,
    this.semMoldura = false,
    this.feedback = true,
    this.celebrar = false,
  });

  @override
  State<ChessBoard> createState() => _ChessBoardState();
}

class _Deslize {
  final int from;
  final int to;
  final Piece piece;
  final bool captura;
  const _Deslize(this.from, this.to, this.piece, this.captura);
}

class _Fantasma {
  final int sq;
  final Piece piece;
  const _Fantasma(this.sq, this.piece);
}

class _ChessBoardState extends State<ChessBoard> with TickerProviderStateMixin {
  late final AnimationController _anim = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 220));
  late final AnimationController _pulso = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 520));

  late List<Piece?> _foto;
  List<_Deslize> _deslizes = const [];
  List<_Fantasma> _fantasmas = const [];
  Set<int> _ocultas = const {};
  bool _emXeque = false;

  @override
  void initState() {
    super.initState();
    _foto = _tirarFoto();
    _anim.addStatusListener((s) {
      if (s == AnimationStatus.completed && mounted) {
        setState(() {
          _deslizes = const [];
          _fantasmas = const [];
          _ocultas = const {};
        });
      }
    });
    _atualizaXeque(inicial: true);
  }

  @override
  void dispose() {
    _anim.dispose();
    _pulso.dispose();
    super.dispose();
  }

  List<Piece?> _tirarFoto() =>
      [for (var i = 0; i < 64; i++) widget.board.pieceAt(i)];

  static bool _igual(Piece? a, Piece? b) =>
      a == null || b == null ? a == b : a.type == b.type && a.color == b.color;

  @override
  void didUpdateWidget(ChessBoard old) {
    super.didUpdateWidget(old);
    _comparaEAnima();
    _atualizaXeque();
  }

  void _atualizaXeque({bool inicial = false}) {
    final agora = widget.board.inCheck;
    if (agora && (!_emXeque || inicial)) {
      _pulso.repeat(reverse: true, count: 6);
    } else if (!agora) {
      _pulso.stop();
      _pulso.value = 0;
    }
    _emXeque = agora;
  }

  void _comparaEAnima() {
    final atual = _tirarFoto();
    final mudou = [
      for (var i = 0; i < 64; i++)
        if (!_igual(_foto[i], atual[i])) i
    ];
    final foto = _foto;
    _foto = atual;
    if (mudou.isEmpty || mudou.length > 6) return;

    final apareceu = [for (final i in mudou) if (atual[i] != null) i];
    final vagou = <int>{
      for (final i in mudou)
        if (atual[i] == null && foto[i] != null) i
    };
    final usadas = <int>{};
    final deslizes = <_Deslize>[];
    for (final a in apareceu) {
      int? src;
      final lf = widget.lastFrom;
      if (widget.lastTo == a &&
          lf != null &&
          vagou.contains(lf) &&
          !usadas.contains(lf)) {
        src = lf;
      } else {
        for (final t in vagou) {
          if (!usadas.contains(t) && _igual(foto[t], atual[a])) {
            src = t;
            break;
          }
        }
      }
      if (src != null) {
        usadas.add(src);
        final cap = foto[a] != null && !_igual(foto[a], atual[a]);
        deslizes.add(_Deslize(src, a, atual[a]!, cap));
      }
    }
    if (deslizes.isEmpty) return;

    final destinos = {for (final d in deslizes) d.to};
    final fantasmas = <_Fantasma>[
      for (final i in mudou)
        if (foto[i] != null &&
            !usadas.contains(i) &&
            (atual[i] == null || destinos.contains(i)))
          _Fantasma(i, foto[i]!)
    ];

    setState(() {
      _deslizes = deslizes;
      _fantasmas = fantasmas;
      _ocultas = destinos;
    });
    _anim.forward(from: 0);

    if (widget.feedback) {
      final b = widget.board;
      FeedbackService.instance.evento(b.isCheckmate
          ? EventoLance.mate
          : b.inCheck
              ? EventoLance.xeque
              : fantasmas.isNotEmpty
                  ? EventoLance.captura
                  : EventoLance.lance);
    }
  }

  int get _checkedSquare {
    if (!widget.board.inCheck) return -1;
    return widget.board.kingSquare(widget.board.turn) ?? -1;
  }

  /// Converte casa do motor -> linha exibida (0 = topo).
  int rowOf(int square) {
    final rank = square ~/ 8;
    return widget.bottomColor == ChessColor.white ? 7 - rank : rank;
  }

  int colOf(int square) => square % 8;

  int sqAt(int row, int col) {
    final rank = widget.bottomColor == ChessColor.white ? 7 - row : row;
    return rank * 8 + col;
  }

  Color _colorOf(int row, int col) {
    final square = sqAt(row, col);
    if (square == widget.selected) return AppColors.select;
    if (square == _checkedSquare) return AppColors.check;
    if (square == widget.hintFrom || square == widget.hintTo) {
      // Amarelo intenso — destaca bem a dica
      return (row + col).isOdd
          ? const Color(0xFFE0A800)
          : const Color(0xFFFFD54F);
    }
    if (square == widget.lastTo || square == widget.lastFrom) {
      return (row + col).isOdd
          ? const Color(0xFFB08D4E)
          : const Color(0xFFF2E08F);
    }
    return (row + col).isOdd ? AppColors.darkSquare : AppColors.lightSquare;
  }

  int _distancia(int a, int b) =>
      math.max(((a % 8) - (b % 8)).abs(), ((a ~/ 8) - (b ~/ 8)).abs());

  Widget _peca(Piece p, double size) => Padding(
        padding: EdgeInsets.only(top: size * 0.02),
        child: PieceIcon(
            piece: p,
            style: widget.pieceStyle,
            size: size * 0.98,
            deCabecaParaBaixo:
                widget.virarPretas && p.color == ChessColor.black),
      );

  Widget _overlay(double sq) {
    if (_deslizes.isEmpty && _fantasmas.isEmpty) return const SizedBox.shrink();
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _anim,
        builder: (context, _) {
          final t = _anim.value;
          final mov = Curves.easeOutCubic.transform(t);
          return Stack(
            clipBehavior: Clip.none,
            children: [
              for (final f in _fantasmas)
                Positioned(
                  left: colOf(f.sq) * sq,
                  top: rowOf(f.sq) * sq,
                  width: sq,
                  height: sq,
                  child: Opacity(
                    opacity: (1 - Curves.easeIn.transform(t)).clamp(0.0, 1.0),
                    child: Transform.scale(
                      scale: 1 - 0.55 * Curves.easeIn.transform(t),
                      child: Center(child: _peca(f.piece, sq)),
                    ),
                  ),
                ),
              for (final d in _deslizes)
                Positioned(
                  left: (colOf(d.from) + (colOf(d.to) - colOf(d.from)) * mov) *
                      sq,
                  top: (rowOf(d.from) + (rowOf(d.to) - rowOf(d.from)) * mov) *
                      sq,
                  width: sq,
                  height: sq,
                  child: Transform.scale(
                    // "pop" ao pousar numa captura
                    scale: d.captura && t > 0.7
                        ? 1 + 0.14 * math.sin(math.pi * ((t - 0.7) / 0.3))
                        : 1,
                    child: Center(child: _peca(d.piece, sq)),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final board = widget.board;
    final reiCaido = board.inCheck && board.isCheckmate
        ? board.kingSquare(board.turn)
        : null;
    return AspectRatio(
      aspectRatio: 1,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final sqSize = constraints.maxWidth / 8;
          final grid = Stack(
            children: [
              Column(
                children: [
                  for (var row = 0; row < 8; row++)
                    Expanded(
                      child: Row(
                        children: [
                          for (var col = 0; col < 8; col++)
                            Expanded(
                              child: _SquareCell(
                                color: _colorOf(row, col),
                                isLight: (row + col).isEven,
                                piece: _ocultas.contains(sqAt(row, col))
                                    ? null
                                    : board.pieceAt(sqAt(row, col)),
                                pieceStyle: widget.pieceStyle,
                                virarPretas: widget.virarPretas,
                                isTarget: widget.legalTargets
                                    .contains(sqAt(row, col)),
                                isSelected: sqAt(row, col) == widget.selected,
                                caido: sqAt(row, col) == reiCaido,
                                distAlvo: widget.selected == null
                                    ? 1
                                    : _distancia(
                                        widget.selected!, sqAt(row, col)),
                                chaveAlvo: widget.selected,
                                pulso: sqAt(row, col) == _checkedSquare
                                    ? _pulso
                                    : null,
                                size: sqSize,
                                onTap: () =>
                                    widget.onSquareTap(sqAt(row, col)),
                                showCoordinates: widget.showCoordinates,
                                coordFile: widget.showCoordinates && row == 7
                                    ? String.fromCharCode('a'.codeUnitAt(0) +
                                        colOf(sqAt(row, col)))
                                    : null,
                                coordRank: widget.showCoordinates && col == 0
                                    ? (sqAt(row, col) ~/ 8 + 1).toString()
                                    : null,
                              ),
                            ),
                        ],
                      ),
                    ),
                ],
              ),
              Positioned.fill(child: _overlay(sqSize)),
              if (widget.hintFrom != null && widget.hintTo != null)
                Positioned.fill(
                  child: IgnorePointer(
                    child: TweenAnimationBuilder<double>(
                      key: ValueKey('seta-${widget.hintFrom}-${widget.hintTo}'),
                      tween: Tween(begin: 0, end: 1),
                      duration: const Duration(milliseconds: 450),
                      curve: Curves.easeOutCubic,
                      builder: (context, t, _) => CustomPaint(
                        painter: _SetaPainter(
                          de: Offset((colOf(widget.hintFrom!) + 0.5) * sqSize,
                              (rowOf(widget.hintFrom!) + 0.5) * sqSize),
                          para: Offset((colOf(widget.hintTo!) + 0.5) * sqSize,
                              (rowOf(widget.hintTo!) + 0.5) * sqSize),
                          progresso: t,
                          largura: sqSize * 0.2,
                          cor: const Color(0xCCE65100),
                        ),
                      ),
                    ),
                  ),
                ),
              if (widget.celebrar && widget.lastTo != null)
                Positioned(
                  left: colOf(widget.lastTo!) * sqSize,
                  top: rowOf(widget.lastTo!) * sqSize,
                  width: sqSize,
                  height: sqSize,
                  child: AnelAcerto(cor: AppColors.ok),
                ),
              if (widget.celebrar) const Positioned.fill(child: Confete()),
            ],
          );
          if (widget.semMoldura) return grid;
          return Container(
            decoration: BoxDecoration(
              border: Border.all(color: AppColors.border, width: 2),
              borderRadius: BorderRadius.circular(8),
              boxShadow: const [
                BoxShadow(
                  color: Colors.black45,
                  blurRadius: 18,
                  offset: Offset(0, 6),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: grid,
            ),
          );
        },
      ),
    );
  }
}

class _SquareCell extends StatelessWidget {
  final Color color;
  final bool isLight;
  final Piece? piece;
  final PieceStyle pieceStyle;
  final bool virarPretas;
  final bool isTarget;
  final bool isSelected;
  final bool caido;
  final int distAlvo;
  final int? chaveAlvo;
  final Animation<double>? pulso;
  final double size;
  final VoidCallback onTap;
  final bool showCoordinates;
  final String? coordFile;
  final String? coordRank;

  const _SquareCell({
    required this.color,
    required this.isLight,
    required this.piece,
    required this.pieceStyle,
    required this.virarPretas,
    required this.isTarget,
    required this.isSelected,
    required this.caido,
    required this.distAlvo,
    required this.chaveAlvo,
    required this.pulso,
    required this.size,
    required this.onTap,
    this.showCoordinates = false,
    this.coordFile,
    this.coordRank,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        color: color,
        child: Stack(
          children: [
            if (pulso != null)
              Positioned.fill(
                child: AnimatedBuilder(
                  animation: pulso!,
                  builder: (context, _) => DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: RadialGradient(colors: [
                        Colors.redAccent.withValues(alpha: 0.75 * pulso!.value),
                        Colors.transparent,
                      ]),
                    ),
                  ),
                ),
              ),
            Positioned.fill(
              child: Center(
                child: isTarget
                    ? TweenAnimationBuilder<double>(
                        key: ValueKey('alvo-$chaveAlvo'),
                        tween: Tween(begin: 0, end: 1),
                        duration:
                            Duration(milliseconds: 110 + 45 * distAlvo),
                        curve: Curves.easeOutBack,
                        builder: (context, v, child) => Transform.scale(
                            scale: v.clamp(0.0, 1.4), child: child),
                        child: Container(
                          width: size * 0.28,
                          height: size * 0.28,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: piece == null
                                ? AppColors.hint
                                : Colors.black.withValues(alpha: 0.35),
                          ),
                        ),
                      )
                    : null,
              ),
            ),
            if (piece != null)
              Positioned.fill(
                child: AnimatedScale(
                  scale: isSelected ? 1.12 : 1,
                  duration: const Duration(milliseconds: 140),
                  curve: Curves.easeOutBack,
                  child: AnimatedSlide(
                    offset: isSelected ? const Offset(0, -0.06) : Offset.zero,
                    duration: const Duration(milliseconds: 140),
                    child: AnimatedRotation(
                    turns: caido ? -0.25 : 0,
                    duration: const Duration(milliseconds: 600),
                    curve: Curves.easeInCubic,
                    child: AnimatedOpacity(
                    opacity: caido ? 0.55 : 1,
                    duration: const Duration(milliseconds: 600),
                    child: Center(
                      child: Padding(
                        padding: EdgeInsets.only(top: size * 0.02),
                        child: PieceIcon(
                            piece: piece!,
                            style: pieceStyle,
                            size: size * 0.98,
                            deCabecaParaBaixo: virarPretas &&
                                piece!.color == ChessColor.black),
                      ),
                    ),
                  ),
                  ),
                  ),
                ),
              ),
            if (showCoordinates && coordRank != null)
              Positioned(
                left: 2,
                top: 1,
                child: Text(coordRank!,
                    style: TextStyle(
                        fontSize: size * 0.22,
                        fontWeight: FontWeight.w700,
                        color: isLight ? Colors.black54 : Colors.white70)),
              ),
            if (showCoordinates && coordFile != null)
              Positioned(
                right: 2,
                bottom: 1,
                child: Text(coordFile!,
                    style: TextStyle(
                        fontSize: size * 0.22,
                        fontWeight: FontWeight.w700,
                        color: isLight ? Colors.black54 : Colors.white70)),
              ),
          ],
        ),
      ),
    );
  }
}

/// Seta que se desenha da casa de origem até a de destino.
class _SetaPainter extends CustomPainter {
  final Offset de;
  final Offset para;
  final double progresso;
  final double largura;
  final Color cor;
  _SetaPainter({
    required this.de,
    required this.para,
    required this.progresso,
    required this.largura,
    required this.cor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final v = para - de;
    final comp = v.distance;
    if (comp == 0) return;
    final dir = v / comp;
    final ponta = de + dir * (comp * progresso);
    final cabeca = largura * 1.9;
    final paint = Paint()
      ..color = cor
      ..strokeWidth = largura
      ..strokeCap = StrokeCap.round;
    final fimHaste = comp * progresso > cabeca ? ponta - dir * cabeca * 0.6 : de;
    canvas.drawLine(de, fimHaste, paint);
    if (comp * progresso > cabeca * 0.8) {
      final n = Offset(-dir.dy, dir.dx);
      final path = Path()
        ..moveTo(ponta.dx, ponta.dy)
        ..lineTo((ponta - dir * cabeca + n * cabeca * 0.6).dx,
            (ponta - dir * cabeca + n * cabeca * 0.6).dy)
        ..lineTo((ponta - dir * cabeca - n * cabeca * 0.6).dx,
            (ponta - dir * cabeca - n * cabeca * 0.6).dy)
        ..close();
      canvas.drawPath(path, Paint()..color = cor);
    }
  }

  @override
  bool shouldRepaint(_SetaPainter old) =>
      old.progresso != progresso || old.de != de || old.para != para;
}
