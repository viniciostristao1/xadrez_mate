import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../engine/go.dart';
import '../theme/app_colors.dart';
import 'pedra.dart';

/// Tabuleiro de Go, desenhado à mão (grade, estrelas, pedras com brilho).
///
/// Animações (todas de uma vez só, sem repetição, então `pumpAndSettle` conclui):
///   - a última pedra "cai" (cresce com um pequeno repique);
///   - as pedras capturadas somem (fadeout);
///   - [pedidosDica] faz um anel de dica pulsar uma vez no ponto [dica];
///   - [tentativasProibidas] faz um X vermelho piscar no ponto [proibido].
class GoTabuleiro extends StatefulWidget {
  final GoPartida partida;
  final ValueChanged<PontoGo>? onTocar;

  /// Pontinhos nos pontos permitidos (o tutorial e a partida livre usam).
  final bool mostrarPermitidos;

  /// Ponto com anel de dica fixo (null = nenhum).
  final PontoGo? dica;

  /// Contador: cada aumento dispara o pulso da dica.
  final int pedidosDica;

  /// Ponto proibido tocado por último (recebe o X).
  final PontoGo? proibido;

  /// Contador: cada aumento dispara o X vermelho.
  final int tentativasProibidas;

  /// Quadradinhos marcando liberdades de uma pedra.
  final List<PontoGo> liberdades;

  /// Território a destacar (casas coloridas com a cor de quem controla).
  final Map<PontoGo, CorGo>? territorio;

  const GoTabuleiro({
    super.key,
    required this.partida,
    this.onTocar,
    this.mostrarPermitidos = true,
    this.dica,
    this.pedidosDica = 0,
    this.proibido,
    this.tentativasProibidas = 0,
    this.liberdades = const [],
    this.territorio,
  });

  @override
  State<GoTabuleiro> createState() => _GoTabuleiroState();
}

class _GoTabuleiroState extends State<GoTabuleiro>
    with TickerProviderStateMixin {
  // Começam em 1 (= terminado): nada anima antes de acontecer algo.
  late final AnimationController _entrada = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 360),
    value: 1,
  );
  late final AnimationController _erro = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 420),
    value: 1,
  );
  late final AnimationController _pulso = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
    value: 1,
  );

  late final AnimationController _terr = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 600),
    value: 1,
  );

  late int _lancesVistos = widget.partida.lances.length;

  @override
  void didUpdateWidget(GoTabuleiro old) {
    super.didUpdateWidget(old);
    final n = widget.partida.lances.length;
    if (n > _lancesVistos) _entrada.forward(from: 0);
    _lancesVistos = n;
    if (widget.tentativasProibidas != old.tentativasProibidas &&
        widget.proibido != null) {
      _erro.forward(from: 0);
    }
    if (widget.territorio != null && old.territorio == null) {
      _terr.forward(from: 0);
    }
    if (widget.pedidosDica != old.pedidosDica && widget.dica != null) {
      _pulso.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _entrada.dispose();
    _erro.dispose();
    _pulso.dispose();
    _terr.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 1,
      child: LayoutBuilder(
        builder: (context, c) {
          final lado = c.biggest.shortestSide;
          final geo = _Geo(lado, widget.partida.tamanho);
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapUp: (d) {
              final p = geo.pontoMaisProximo(d.localPosition);
              if (p != null) widget.onTocar?.call(p);
            },
            child: CustomPaint(
              size: Size.square(lado),
              painter: _PintorGo(
                widget,
                geo,
                _entrada,
                _erro,
                _pulso,
                _terr,
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Geometria do tabuleiro quadrado: [lado] em pixels, [n] cruzamentos por lado.
class _Geo {
  final double lado;
  final int n;
  final double margem;
  final double passo;

  /// Medida das pedras e das marcas: a do 13×13, seja qual for o tabuleiro.
  final double casa;

  // A margem é meio espaçamento: a pedra da borda cabe inteira na madeira. Com margem pequena, as pedras das bordas saíam do
  // tabuleiro e eram cortadas.
  _Geo(this.lado, this.n)
      : margem = lado / n / 2,
        passo = lado / n,
        casa = casaDaPedra(lado, n);

  Offset ponto(int x, int y) => Offset(margem + x * passo, margem + y * passo);

  /// Cruzamento mais próximo do toque (null se o toque foi longe do tabuleiro).
  PontoGo? pontoMaisProximo(Offset o) {
    final meia = passo * 0.5;
    final fim = margem + (n - 1) * passo;
    if (o.dx < margem - meia ||
        o.dx > fim + meia ||
        o.dy < margem - meia ||
        o.dy > fim + meia) {
      return null;
    }
    int limitar(double v) => math.min(math.max(v.round(), 0), n - 1);
    return (
      x: limitar((o.dx - margem) / passo),
      y: limitar((o.dy - margem) / passo),
    );
  }
}

/// Estrelas (pontos de referência) conforme o tamanho do tabuleiro.
List<PontoGo> _estrelas(int n) {
  if (n == 19) {
    return [for (final x in [3, 9, 15]) for (final y in [3, 9, 15]) (x: x, y: y)];
  }
  if (n == 13) {
    return [
      for (final p in [3, 9]) for (final q in [3, 9]) (x: p, y: q),
      (x: 6, y: 6),
    ];
  }
  if (n == 9) {
    return [
      for (final p in [2, 6]) for (final q in [2, 6]) (x: p, y: q),
      (x: 4, y: 4),
    ];
  }
  final c = n ~/ 2;
  return [(x: c, y: c)];
}

class _PintorGo extends CustomPainter {
  final GoTabuleiro w;
  final _Geo geo;
  final Animation<double> entrada;
  final Animation<double> erro;
  final Animation<double> pulso;
  final Animation<double> animTerr;

  _PintorGo(this.w, this.geo, this.entrada, this.erro, this.pulso, this.animTerr)
      : super(repaint: Listenable.merge([entrada, erro, pulso, animTerr]));

  GoPartida get p => w.partida;
  int get n => p.tamanho;

  @override
  void paint(Canvas canvas, Size size) {
    final r = geo.casa * 0.46; // raio da pedra (ver `pedra.dart`)
    final lado = geo.lado;

    // madeira
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(0, 0, lado, lado),
        Radius.circular(lado * 0.02),
      ),
      Paint()..color = AppColors.goMadeira,
    );

    // grade
    final linha = Paint()
      ..color = AppColors.goTinta.withValues(alpha: 0.8)
      ..strokeWidth = math.max(1.0, lado / 420)
      ..strokeCap = StrokeCap.square;
    for (var i = 0; i < n; i++) {
      canvas.drawLine(geo.ponto(0, i), geo.ponto(n - 1, i), linha);
      canvas.drawLine(geo.ponto(i, 0), geo.ponto(i, n - 1), linha);
    }
    final estrela = Paint()..color = AppColors.goTinta;
    for (final e in _estrelas(n)) {
      canvas.drawCircle(geo.ponto(e.x, e.y), geo.casa * 0.11, estrela);
    }

    // território (quadradinhos coloridos nas casas controladas)
    final terr = w.territorio;
    if (terr != null) {
      for (final e in terr.entries) {
        final cor = e.value == CorGo.preto
            ? AppColors.goPedraPreta
            : AppColors.goPedraBranca;
        final c = geo.ponto(e.key.x, e.key.y);
        canvas.drawRect(
          Rect.fromCenter(
              center: c,
              width: geo.casa * 0.36 * (0.4 + 0.6 * animTerr.value),
              height: geo.casa * 0.36 * (0.4 + 0.6 * animTerr.value)),
          Paint()..color = cor.withValues(alpha: 0.75 * animTerr.value),
        );
      }
    }

    // liberdades (quadradinhos de contorno)
    final contorno = Paint()
      ..color = AppColors.select
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(2.0, lado / 200);
    for (final l in w.liberdades) {
      canvas.drawRect(
        Rect.fromCenter(
            center: geo.ponto(l.x, l.y),
            width: geo.casa * 0.5,
            height: geo.casa * 0.5),
        contorno,
      );
    }

    // jogadas permitidas (pontinhos)
    final ultimo = p.lances.isEmpty ? null : p.lances.last;
    if (w.mostrarPermitidos && !p.encerrada) {
      final pontinho = Paint()..color = AppColors.goPontinho;
      for (final q in p.jogadasPermitidas()) {
        canvas.drawCircle(geo.ponto(q.x, q.y), geo.casa * 0.12, pontinho);
      }
    }

    // pedras (exceto a que acabou de cair, desenhada à parte com animação)
    final animUltimo = ultimo?.ponto;
    for (var y = 0; y < n; y++) {
      for (var x = 0; x < n; x++) {
        final cor = p.corEm(x, y);
        if (cor == null) continue;
        if (animUltimo != null && animUltimo.x == x && animUltimo.y == y) {
          continue;
        }
        _pedra(canvas, geo.ponto(x, y), r, cor, 1);
      }
    }

    // pedras capturadas no último lance: somem aos poucos
    if (ultimo != null && entrada.value < 1) {
      final sumindo = 1 - entrada.value;
      for (final c in ultimo.capturadas) {
        _pedra(
            canvas,
            geo.ponto(c.x, c.y) - Offset(0, geo.casa * 0.4 * entrada.value),
            r * (0.6 + 0.4 * sumindo),
            ultimo.cor.oposta,
            sumindo);
      }
    }

    // última pedra: cai com um pequeno repique
    if (animUltimo != null) {
      final cor = p.corEm(animUltimo.x, animUltimo.y);
      if (cor != null) {
        final escala = entrada.value >= 1
            ? 1.0
            : 0.3 + 0.7 * Curves.easeOutBack.transform(entrada.value);
        _pedra(canvas, geo.ponto(animUltimo.x, animUltimo.y), r * escala, cor, 1);
        // marcador do último lance (só depois que ela pousou)
        if (entrada.value >= 1) {
          canvas.drawRect(
            Rect.fromCenter(
              center: geo.ponto(animUltimo.x, animUltimo.y),
              width: r * 0.55,
              height: r * 0.55,
            ),
            Paint()
              ..color = cor == CorGo.preto
                  ? AppColors.goPedraBranca
                  : AppColors.goPedraPreta,
          );
        }
      }
    }

    // dica: anel fixo + pulso único
    final d = w.dica;
    if (d != null) {
      final c = geo.ponto(d.x, d.y);
      canvas.drawCircle(
        c,
        geo.casa * 0.5,
        Paint()
          ..color = AppColors.accent
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(2.5, lado / 160),
      );
      if (pulso.value < 1) {
        final t = pulso.value;
        canvas.drawCircle(
          c,
          geo.casa * (0.5 + 0.45 * t),
          Paint()
            ..color = AppColors.accent.withValues(alpha: (1 - t) * 0.9)
            ..style = PaintingStyle.stroke
            ..strokeWidth = math.max(2.0, lado / 200),
        );
      }
    }

    // proibido: X vermelho que some
    final pr = w.proibido;
    if (pr != null && erro.value < 1) {
      final a = 1 - erro.value;
      final c = geo.ponto(pr.x, pr.y);
      final h = geo.casa * 0.22;
      final x = Paint()
        ..color = AppColors.danger.withValues(alpha: a)
        ..strokeWidth = math.max(3.0, lado / 130)
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(c.translate(-h, -h), c.translate(h, h), x);
      canvas.drawLine(c.translate(h, -h), c.translate(-h, h), x);
    }
  }

  void _pedra(Canvas canvas, Offset c, double r, CorGo cor, double opacidade) {
    if (r <= 0 || opacidade <= 0) return;
    final base = cor == CorGo.preto
        ? AppColors.goPedraPreta
        : AppColors.goPedraBranca;
    // sombra
    canvas.drawCircle(
      c.translate(r * 0.08, r * 0.14),
      r,
      Paint()..color = Colors.black.withValues(alpha: 0.32 * opacidade),
    );
    // corpo com brilho no canto superior esquerdo
    final claro = Color.lerp(base, Colors.white, cor == CorGo.preto ? 0.32 : 0.0)!;
    // o fade entra nas próprias cores do gradiente (com shader, a cor do Paint não é usada)
    final grad = RadialGradient(
      center: const Alignment(-0.35, -0.4),
      radius: 0.95,
      colors: [
        claro.withValues(alpha: opacidade),
        base.withValues(alpha: opacidade),
      ],
    );
    canvas.drawCircle(
      c,
      r,
      Paint()..shader = grad.createShader(Rect.fromCircle(center: c, radius: r)),
    );
  }

  @override
  bool shouldRepaint(covariant _PintorGo old) => true;
}
