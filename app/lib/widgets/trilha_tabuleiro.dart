import 'dart:math';

import 'package:flutter/material.dart';

import '../engine/trilha.dart';
import '../theme/app_colors.dart';
import 'pedra.dart';

/// Que parte da última jogada o tabuleiro anima: ela inteira, ou só a peça
/// saindo (quem jogou já viu a sua andar enquanto escolhia qual tirar).
enum AnimaTrilha { jogada, tirada }

/// Medidas do tabuleiro de [lado] pixels.
class GeoTrilha {
  final double lado;

  /// Distância entre dois pontos vizinhos do quadrado de dentro.
  final double passo;
  final double moldura;

  GeoTrilha(this.lado)
    : moldura = lado * .028,
      passo = lado * (1 - 2 * .028) / 7.08;

  Offset ponto(int p) {
    final (x, y) = gradeTrilha[p];
    final m = moldura + passo * .54;
    return Offset(m + x * passo, m + y * passo);
  }

  int? pontoEm(Offset o) {
    var melhor = 0;
    for (var p = 1; p < pontosTrilha; p++) {
      if ((ponto(p) - o).distance < (ponto(melhor) - o).distance) melhor = p;
    }
    return (ponto(melhor) - o).distance <= passo * .62 ? melhor : null;
  }
}

/// O tabuleiro da Trilha, com as cores do da série. Conjuntos de pontos são
/// bits, como no motor. As animações correm uma vez só (sem repetição infinita,
/// para o `pumpAndSettle` dos testes concluir).
class TrilhaTabuleiro extends StatefulWidget {
  final PosicaoTrilha pos;
  final ValueChanged<int>? onTocar;

  /// A última jogada: deixa o rastro dela e, quando [numero] muda, anima [anima].
  final JogadaTrilha? ultima;
  final int numero;
  final AnimaTrilha? anima;

  /// Peça tocada para andar e aonde ela pode ir.
  final int? escolhida;
  final int destinos;

  /// Peças que podem andar (anel fino).
  final int moviveis;

  /// Peças que podem sair (anel vermelho). As outras da mesma cor ganham um
  /// cadeado.
  final int tiraveis;

  /// Pontos onde o rival fecharia uma trilha.
  final int perigo;

  /// Anéis dourados: de onde sai, aonde vai, ou qual tirar. Mudar [pedidos]
  /// faz os anéis pulsarem.
  final int dica;
  final int pedidos;

  /// Toque que não valeu: um X que some. Mudar [tentativas] repete.
  final int? proibido;
  final int tentativas;

  /// Só estes pontos ficam acesos; 0 = todos.
  final int foco;

  /// Ligação que parece valer e não vale (lição das diagonais).
  final (int, int)? risco;

  /// Cabe no vão do meio.
  final Widget? centro;

  const TrilhaTabuleiro({
    super.key,
    required this.pos,
    this.onTocar,
    this.ultima,
    this.numero = 0,
    this.anima,
    this.escolhida,
    this.destinos = 0,
    this.moviveis = 0,
    this.tiraveis = 0,
    this.perigo = 0,
    this.dica = 0,
    this.pedidos = 0,
    this.proibido,
    this.tentativas = 0,
    this.foco = 0,
    this.risco,
    this.centro,
  });

  @override
  State<TrilhaTabuleiro> createState() => _TrilhaTabuleiroState();
}

class _TrilhaTabuleiroState extends State<TrilhaTabuleiro>
    with TickerProviderStateMixin {
  // começam em 1, que é "terminado"
  late final _jogada = AnimationController(vsync: this, value: 1);
  late final _erro = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 520),
    value: 1,
  );
  late final _pulso = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 1500),
    value: 1,
  );

  @override
  void initState() {
    super.initState();
    _animar();
    if (widget.dica | widget.foco != 0) _pulso.forward(from: 0);
  }

  @override
  void didUpdateWidget(TrilhaTabuleiro old) {
    super.didUpdateWidget(old);
    if (widget.numero != old.numero) _animar();
    if (widget.tentativas != old.tentativas && widget.proibido != null) {
      _erro.forward(from: 0);
    }
    if (widget.pedidos != old.pedidos ||
        widget.foco != old.foco && widget.foco != 0) {
      _pulso.forward(from: 0);
    }
  }

  void _animar() {
    final u = widget.ultima;
    if (u == null || widget.anima == null) {
      _jogada.value = 1;
      return;
    }
    _jogada.duration = Duration(
      milliseconds: u.tira == null
          ? 340
          : widget.anima == AnimaTrilha.tirada
          ? 460
          : 1050,
    );
    _jogada.forward(from: 0);
  }

  @override
  void dispose() {
    _jogada.dispose();
    _erro.dispose();
    _pulso.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AspectRatio(
    aspectRatio: 1,
    child: LayoutBuilder(
      builder: (context, c) {
        final geo = GeoTrilha(c.biggest.shortestSide);
        return Semantics(
          label: 'Tabuleiro da Trilha',
          child: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapUp: (d) {
              final p = geo.pontoEm(d.localPosition);
              if (p != null) widget.onTocar?.call(p);
            },
            child: CustomPaint(
              size: Size.square(geo.lado),
              painter: _Pintor(widget, geo, _jogada, _erro, _pulso),
              child: widget.centro == null
                  ? null
                  : Center(
                      child: SizedBox.square(
                        dimension: geo.passo * 1.15,
                        child: Center(child: widget.centro),
                      ),
                    ),
            ),
          ),
        );
      },
    ),
  );
}

class _Pintor extends CustomPainter {
  final TrilhaTabuleiro w;
  final GeoTrilha geo;
  final Animation<double> jogada, erro, pulso;

  _Pintor(this.w, this.geo, this.jogada, this.erro, this.pulso)
    : super(repaint: Listenable.merge([jogada, erro, pulso]));

  double get s => geo.passo;
  double get raio => raioPedra(geo.lado);

  static const _ouro = AppColors.trilhaOuro;
  static const _perigo = AppColors.trilhaPerigo;

  Paint _traco(Color cor, double largura) => Paint()
    ..color = cor
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round
    ..strokeWidth = largura;

  /// Quanto a peça que andou já andou, e quanto a que sai já saiu.
  (double, double) get _tempo {
    final v = jogada.value;
    if (w.ultima?.tira == null) return (v, 1);
    return w.anima == AnimaTrilha.tirada
        ? (1, v)
        : ((v / .34).clamp(0, 1), ((v - .52) / .48).clamp(0, 1));
  }

  @override
  void paint(Canvas canvas, Size size) {
    _fundo(canvas);
    final (andou, saiu) = _tempo;
    final u = w.ultima;

    // a trilha que a última jogada fechou
    final fechada = u == null || andou < 1 ? 0 : w.pos.trilhasEm(u.para);
    for (final l in linhasTrilha) {
      if (bitsDe(l) & ~fechada != 0) continue;
      final a = geo.ponto(l.first), b = geo.ponto(l.last);
      canvas
        ..drawLine(
          a,
          b,
          _traco(_ouro.withValues(alpha: .55), s * .26)
            ..maskFilter = MaskFilter.blur(BlurStyle.normal, s * .1),
        )
        ..drawLine(a, b, _traco(_ouro, s * .13));
    }

    final ponto = Paint()..color = AppColors.trilhaLinha;
    for (final p in pontosDe(w.pos.vazios)) {
      canvas.drawCircle(geo.ponto(p), raio * .55, ponto);
    }

    // de onde saiu a última peça
    if (u?.de != null && w.pos.corEm(u!.para) != null) {
      canvas
        ..drawLine(
          geo.ponto(u.de!),
          geo.ponto(u.para),
          _traco(const Color(0x55000000), s * .1),
        )
        ..drawCircle(
          geo.ponto(u.de!),
          raio * .9,
          _traco(const Color(0x77000000), s * .045),
        );
    }

    for (final p in pontosDe(w.perigo)) {
      canvas
        ..drawCircle(
          geo.ponto(p),
          raio * .95,
          Paint()..color = _perigo.withValues(alpha: .5),
        )
        ..drawCircle(geo.ponto(p), raio * .95, _traco(_perigo, s * .055));
    }

    for (final p in pontosDe(w.destinos)) {
      canvas
        ..drawCircle(geo.ponto(p), raio * .8, Paint()..color = _ouro)
        ..drawCircle(geo.ponto(p), raio * .8, _traco(Colors.white, s * .04));
    }

    _pecas(canvas, andou, saiu);
    _dica(canvas);
    _riscoEProibido(canvas);
    if (w.foco != 0) _holofote(canvas);
  }

  void _fundo(Canvas canvas) {
    final fora = Offset.zero & Size.square(geo.lado);
    final dentro = fora.deflate(geo.moldura);
    canvas
      ..drawRRect(
        RRect.fromRectAndRadius(fora, Radius.circular(s * .3)),
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              AppColors.trilhaMadeira,
              Color.lerp(AppColors.trilhaMadeira, Colors.black, .32)!,
            ],
          ).createShader(fora),
      )
      ..drawRRect(
        RRect.fromRectAndRadius(dentro, Radius.circular(s * .16)),
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [AppColors.trilhaClaro, AppColors.trilhaEscuro],
          ).createShader(dentro),
      );
    final linha = _traco(AppColors.trilhaLinha, s * .085);
    for (final l in linhasTrilha) {
      canvas.drawLine(geo.ponto(l.first), geo.ponto(l.last), linha);
    }
  }

  void _pecas(Canvas canvas, double andou, double saiu) {
    final u = w.ultima;
    final tirando = w.tiraveis != 0;
    for (final cor in CorTrilha.values) {
      for (final p in pontosDe(w.pos.bits(cor))) {
        if (p == u?.para) continue;
        _peca(canvas, geo.ponto(p), cor, escala: p == w.escolhida ? 1.1 : 1);
        final daVezDeSair = tirando && cor != w.pos.vez;
        if (daVezDeSair && w.tiraveis & 1 << p == 0) _cadeado(canvas, p, cor);
        if (daVezDeSair && w.tiraveis & 1 << p != 0) {
          _anel(canvas, p, _perigo, .08);
        } else if (p == w.escolhida) {
          _anel(canvas, p, _ouro, .08);
        } else if (w.moviveis & 1 << p != 0) {
          _anel(canvas, p, _ouro.withValues(alpha: .8), .04);
        }
      }
    }

    // a peça que sai: fica vermelha, encolhe e some
    if (u?.tira != null && saiu < 1) {
      final c = geo.ponto(u!.tira!), cor = w.pos.vez;
      _peca(
        canvas,
        c.translate(0, -s * .3 * saiu),
        cor,
        escala: 1 - .5 * saiu,
        opacidade: 1 - saiu,
      );
      canvas.drawCircle(
        c,
        raio * (1.1 + .5 * saiu),
        _traco(_perigo.withValues(alpha: 1 - saiu), s * .09),
      );
    }

    // a última a chegar vai por cima das outras
    final cor = u == null ? null : w.pos.corEm(u.para);
    if (cor == null) return;
    final fim = geo.ponto(u!.para);
    final t = Curves.easeOutCubic.transform(andou);
    if (u.de != null) {
      _peca(
        canvas,
        Offset.lerp(geo.ponto(u.de!), fim, t)!,
        cor,
        escala: 1 + .12 * sin(pi * t),
      );
    } else {
      _peca(
        canvas,
        fim,
        cor,
        escala: andou >= 1 ? 1 : 1.5 - .5 * t,
        opacidade: min(1, andou * 2),
      );
    }
    if (andou < 1) return;
    if (u.para == w.escolhida) {
      _anel(canvas, u.para, _ouro, .08);
    } else if (tirando && cor != w.pos.vez) {
      if (w.tiraveis & 1 << u.para != 0) {
        _anel(canvas, u.para, _perigo, .08);
      } else {
        _cadeado(canvas, u.para, cor);
      }
    } else {
      // ponto no meio: foi esta a última jogada
      canvas.drawCircle(
        fim,
        raio * .24,
        Paint()
          ..color = cor == CorTrilha.preto
              ? AppColors.trilhaBranca
              : AppColors.trilhaPreta,
      );
      if (w.moviveis & 1 << u.para != 0) {
        _anel(canvas, u.para, _ouro.withValues(alpha: .8), .045);
      }
    }
  }

  void _anel(Canvas canvas, int p, Color cor, double largura) =>
      canvas.drawCircle(
        geo.ponto(p),
        raio + s * largura * .55,
        _traco(cor, s * largura),
      );

  void _peca(
    Canvas canvas,
    Offset c,
    CorTrilha cor, {
    double escala = 1,
    double opacidade = 1,
  }) {
    if (opacidade <= 0) return;
    final r = raio * escala;
    final preta = cor == CorTrilha.preto;
    final base = preta ? AppColors.trilhaPreta : AppColors.trilhaBranca;
    final claro = Color.lerp(base, Colors.white, preta ? .26 : .6)!;
    final escuro = Color.lerp(base, Colors.black, preta ? .3 : .14)!;
    canvas
      ..drawCircle(
        c.translate(0, r * .16),
        r,
        Paint()
          ..color = Colors.black.withValues(alpha: .38 * opacidade)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * .12),
      )
      ..drawCircle(
        c,
        r,
        Paint()
          ..shader = RadialGradient(
            center: const Alignment(-.4, -.5),
            radius: 1.25,
            colors: [
              claro.withValues(alpha: opacidade),
              base.withValues(alpha: opacidade),
              escuro.withValues(alpha: opacidade),
            ],
            stops: const [0, .5, 1],
          ).createShader(Rect.fromCircle(center: c, radius: r)),
      )
      // friso da borda, como numa peça torneada
      ..drawCircle(
        c,
        r * .76,
        _traco(
          (preta ? Colors.white : Colors.black).withValues(
            alpha: .13 * opacidade,
          ),
          r * .07,
        ),
      );
  }

  void _cadeado(Canvas canvas, int p, CorTrilha cor) {
    final c = geo.ponto(p).translate(0, raio * .1), l = raio * .95;
    final tinta = cor == CorTrilha.preto
        ? AppColors.trilhaBranca
        : AppColors.trilhaPreta;
    canvas
      ..drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(
            center: c.translate(0, l * .16),
            width: l,
            height: l * .72,
          ),
          Radius.circular(l * .14),
        ),
        Paint()..color = tinta,
      )
      ..drawArc(
        Rect.fromCenter(
          center: c.translate(0, -l * .2),
          width: l * .6,
          height: l * .7,
        ),
        pi,
        pi,
        false,
        _traco(tinta, l * .15)..strokeCap = StrokeCap.butt,
      );
  }

  /// Duas ondas saindo do anel; no fim ele fica parado.
  double get _onda => pulso.value >= 1 ? 0 : pulso.value * 2 % 1;

  void _dica(Canvas canvas) {
    if (w.dica == 0) return;
    for (final p in pontosDe(w.dica)) {
      final c = geo.ponto(p);
      canvas.drawCircle(c, raio + s * .08, _traco(_ouro, s * .1));
      if (_onda > 0) {
        canvas.drawCircle(
          c,
          raio + s * (.08 + .32 * _onda),
          _traco(_ouro.withValues(alpha: 1 - _onda), s * .07),
        );
      }
    }
  }

  void _riscoEProibido(Canvas canvas) {
    void xis(Offset c, double h, double opacidade) {
      for (final (cor, l) in [(Colors.white, s * .2), (_perigo, s * .12)]) {
        final t = _traco(cor.withValues(alpha: opacidade), l);
        canvas
          ..drawLine(c.translate(-h, -h), c.translate(h, h), t)
          ..drawLine(c.translate(h, -h), c.translate(-h, h), t);
      }
    }

    final r = w.risco;
    if (r != null) {
      final a = geo.ponto(r.$1), b = geo.ponto(r.$2);
      canvas.drawLine(a, b, _traco(_perigo, s * .09));
      // no vão entre os dois primeiros pontos, para não tapar a peça do meio
      final longe = (a - b).distance > s * 2.5;
      xis(Offset.lerp(a, b, longe ? .25 : .5)!, s * .17, 1);
    }
    if (w.proibido != null && erro.value < 1) {
      xis(geo.ponto(w.proibido!), s * .2, 1 - erro.value);
    }
  }

  /// Escurece tudo menos os pontos de [TrilhaTabuleiro.foco] (e as linhas que
  /// ficam inteiras dentro dele).
  void _holofote(Canvas canvas) {
    var aceso = Path();
    for (final p in pontosDe(w.foco)) {
      aceso.addOval(Rect.fromCircle(center: geo.ponto(p), radius: raio * 1.75));
    }
    for (final l in linhasTrilha) {
      if (bitsDe(l) & ~w.foco != 0) continue;
      final faixa = Path()
        ..addRRect(
          RRect.fromRectAndRadius(
            Rect.fromPoints(
              geo.ponto(l.first),
              geo.ponto(l.last),
            ).inflate(raio * 1.75),
            Radius.circular(raio * 1.75),
          ),
        );
      aceso = Path.combine(PathOperation.union, aceso, faixa);
    }
    final tudo = Path()
      ..addRRect(
        RRect.fromRectAndRadius(
          Offset.zero & Size.square(geo.lado),
          Radius.circular(s * .3),
        ),
      );
    canvas
      ..drawPath(
        Path.combine(PathOperation.difference, tudo, aceso),
        Paint()..color = const Color(0x96061B1C),
      )
      ..drawPath(aceso, _traco(_ouro, s * .06));
    if (_onda > 0) {
      canvas.drawPath(
        aceso,
        _traco(_ouro.withValues(alpha: .7 * (1 - _onda)), s * .3 * _onda),
      );
    }
  }

  @override
  bool shouldRepaint(_Pintor old) => true;
}
