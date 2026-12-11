import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Entra com escala "de mola" + fade, depois de um atraso opcional.
class EntradaElastica extends StatelessWidget {
  final Widget child;
  final Duration atraso;
  final Duration duracao;
  const EntradaElastica({
    super.key,
    required this.child,
    this.atraso = Duration.zero,
    this.duracao = const Duration(milliseconds: 650),
  });

  @override
  Widget build(BuildContext context) {
    final total = duracao + atraso;
    final inicio = atraso.inMilliseconds / total.inMilliseconds;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: total,
      builder: (context, t, child) {
        final v = ((t - inicio) / (1 - inicio)).clamp(0.0, 1.0);
        final escala = Curves.elasticOut.transform(v);
        return Opacity(
          opacity: Curves.easeOut.transform(math.min(1, v * 2.5)),
          child: Transform.scale(scale: 0.6 + 0.4 * escala, child: child),
        );
      },
      child: child,
    );
  }
}

/// Número que "conta" do valor `de` até `ate` (inteiros).
class ContadorAnimado extends StatelessWidget {
  final int de;
  final int ate;
  final Duration duracao;
  final Duration atraso;
  final Widget Function(BuildContext context, int valor) builder;
  const ContadorAnimado({
    super.key,
    required this.de,
    required this.ate,
    required this.builder,
    this.duracao = const Duration(milliseconds: 900),
    this.atraso = const Duration(milliseconds: 250),
  });

  @override
  Widget build(BuildContext context) {
    final total = duracao + atraso;
    final inicio = atraso.inMilliseconds / total.inMilliseconds;
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: total,
      builder: (context, t, _) {
        final v = Curves.easeOutCubic
            .transform(((t - inicio) / (1 - inicio)).clamp(0.0, 1.0));
        return builder(context, (de + (ate - de) * v).round());
      },
    );
  }
}

/// Anel que se expande e some (acerto na casa de destino).
class AnelAcerto extends StatelessWidget {
  final Color cor;
  const AnelAcerto({super.key, required this.cor});

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: TweenAnimationBuilder<double>(
        tween: Tween(begin: 0, end: 1),
        duration: const Duration(milliseconds: 750),
        curve: Curves.easeOutCubic,
        builder: (context, t, _) => LayoutBuilder(
          builder: (context, c) => Center(
            child: Container(
              width: c.maxWidth * (0.6 + 1.6 * t),
              height: c.maxHeight * (0.6 + 1.6 * t),
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                    color: cor.withValues(alpha: 1 - t), width: 3.5 * (1 - t) + 0.5),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Confete leve que cai uma vez (sem pacote). Ocupa o espaço do pai.
class Confete extends StatefulWidget {
  final int quantidade;
  const Confete({super.key, this.quantidade = 46});

  @override
  State<Confete> createState() => _ConfeteState();
}

class _ConfeteState extends State<Confete> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
      vsync: this, duration: const Duration(milliseconds: 2400))
    ..forward();
  late final List<_Particula> _ps = () {
    final r = math.Random(7);
    return [
      for (var i = 0; i < widget.quantidade; i++)
        _Particula(
          x: r.nextDouble(),
          atraso: r.nextDouble() * 0.35,
          vel: 0.6 + r.nextDouble() * 0.5,
          giro: r.nextDouble() * 6,
          balanco: r.nextDouble() * 2 * math.pi,
          cor: const [
            Color(0xFFFFD54F),
            Color(0xFFEF5350),
            Color(0xFF66BB6A),
            Color(0xFF42A5F5),
            Color(0xFFAB47BC),
          ][i % 5],
        )
    ];
  }();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: RepaintBoundary(
        child: AnimatedBuilder(
          animation: _c,
          builder: (context, _) =>
              CustomPaint(painter: _ConfetePainter(_ps, _c.value), size: Size.infinite),
        ),
      ),
    );
  }
}

class _Particula {
  final double x, atraso, vel, giro, balanco;
  final Color cor;
  const _Particula(
      {required this.x,
      required this.atraso,
      required this.vel,
      required this.giro,
      required this.balanco,
      required this.cor});
}

class _ConfetePainter extends CustomPainter {
  final List<_Particula> ps;
  final double t;
  _ConfetePainter(this.ps, this.t);

  @override
  void paint(Canvas canvas, Size size) {
    for (final p in ps) {
      final v = ((t - p.atraso) / (1 - p.atraso)).clamp(0.0, 1.0);
      if (v <= 0) continue;
      final y = -12 + (size.height + 24) * v * p.vel;
      final x = p.x * size.width + math.sin(v * 6 + p.balanco) * 14;
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(v * p.giro * 6);
      final paint = Paint()
        ..color = p.cor.withValues(alpha: (1 - v * v).clamp(0.0, 1.0));
      canvas.drawRect(const Rect.fromLTWH(-3, -2, 6, 4), paint);
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_ConfetePainter old) => old.t != t;
}
