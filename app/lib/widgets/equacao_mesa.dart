import 'dart:math';

import 'package:flutter/material.dart';

// A mesa do Equation HL: feltro, placas dos jogadores, fichas e pote.

/// Dourado da mesa (fichas, brilho e selos).
const ouroMesa = Color(0xFFE8C468);

/// Ficha de cassino desenhada.
class Ficha extends StatelessWidget {
  final double tamanho;
  final Color cor;
  const Ficha({super.key, this.tamanho = 18, this.cor = const Color(0xFFB3202E)});

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size.square(tamanho), painter: _PintorFicha(cor));
}

class _PintorFicha extends CustomPainter {
  final Color cor;
  const _PintorFicha(this.cor);

  @override
  void paint(Canvas canvas, Size size) {
    final r = size.width / 2;
    final c = Offset(r, r);
    canvas.drawCircle(c, r, Paint()..color = cor);
    final branco = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.stroke
      ..strokeWidth = r * 0.28;
    for (var i = 0; i < 6; i++) {
      canvas.drawArc(Rect.fromCircle(center: c, radius: r * 0.84),
          i * pi / 3, pi / 9, false, branco);
    }
    canvas.drawCircle(c, r * 0.45, branco..strokeWidth = r * 0.1);
  }

  @override
  bool shouldRepaint(_PintorFicha antigo) => antigo.cor != cor;
}

/// O feltro verde onde ficam os dois jogadores e o pote.
class MesaDeFeltro extends StatelessWidget {
  final List<Widget> children;
  const MesaDeFeltro({super.key, required this.children});

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: const EdgeInsets.fromLTRB(6, 10, 6, 12),
        decoration: BoxDecoration(
          gradient: const RadialGradient(
              radius: 0.9, colors: [Color(0xFF146B5F), Color(0xFF0A3B37)]),
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: const Color(0xFF8A6B33), width: 3),
          boxShadow: const [
            BoxShadow(color: Colors.black45, blurRadius: 10, offset: Offset(0, 4))
          ],
        ),
        child: Column(children: children),
      );
}

/// Placa com o nome do jogador e as fichas dele.
class PlacaJogador extends StatelessWidget {
  final String nome;
  final int fichas;
  final bool rival;
  const PlacaJogador(
      {super.key, required this.nome, required this.fichas, this.rival = false});

  @override
  Widget build(BuildContext context) {
    final cor = rival ? const Color(0xFFD9606B) : const Color(0xFF5B9DF5);
    return FittedBox(
      fit: BoxFit.scaleDown,
      child: Container(
        padding: const EdgeInsets.fromLTRB(4, 4, 14, 4),
        decoration: BoxDecoration(
          color: const Color(0xCC07201E),
          borderRadius: BorderRadius.circular(30),
          border: Border.all(color: cor, width: 1.6),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircleAvatar(
              radius: 15,
              backgroundColor: cor,
              child: Icon(rival ? Icons.smart_toy : Icons.person,
                  size: 19, color: Colors.white),
            ),
            const SizedBox(width: 8),
            Text(nome,
                style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                    fontSize: 16)),
            const SizedBox(width: 12),
            const Ficha(),
            const SizedBox(width: 5),
            Text('$fichas',
                style: const TextStyle(
                    color: ouroMesa, fontWeight: FontWeight.w900, fontSize: 19)),
          ],
        ),
      ),
    );
  }
}

/// O pote no centro da mesa, com o que mais houver para avisar embaixo.
class PoteMesa extends StatelessWidget {
  final int pote;
  final List<Widget> avisos;
  const PoteMesa({super.key, required this.pote, this.avisos = const []});

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
        child: Column(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 5),
              decoration: BoxDecoration(
                color: const Color(0x66000000),
                borderRadius: BorderRadius.circular(30),
                border: Border.all(color: ouroMesa, width: 1.4),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Ficha(tamanho: 22, cor: Color(0xFFC9971B)),
                  const SizedBox(width: 8),
                  const Text('POTE',
                      style: TextStyle(
                          color: Colors.white70,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 2,
                          fontSize: 13)),
                  const SizedBox(width: 10),
                  Text('$pote',
                      style: const TextStyle(
                          color: ouroMesa,
                          fontWeight: FontWeight.w900,
                          fontSize: 24)),
                ],
              ),
            ),
            ...avisos,
          ],
        ),
      );
}

/// Moldura dourada acesa em volta do que acabou de mudar.
class Brilho extends StatelessWidget {
  final Widget child;
  final double raio;
  const Brilho({super.key, required this.child, this.raio = 10});

  /// Quanto a moldura ocupa de cada lado (para alinhar o vizinho).
  static const borda = 5.0;

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.all(2.5),
        decoration: BoxDecoration(
          color: const Color(0xFF07302D),
          borderRadius: BorderRadius.circular(raio),
          border: Border.all(color: ouroMesa, width: 2.5),
          boxShadow: const [
            BoxShadow(color: Color(0xA6E8C468), blurRadius: 16, spreadRadius: 1)
          ],
        ),
        child: child,
      );
}

/// Etiqueta curta: "chegou agora", "Baixo", "apostou 2".
class Selo extends StatelessWidget {
  final String texto;
  final Color cor, tinta;
  const Selo(this.texto,
      {super.key, this.cor = ouroMesa, this.tinta = Colors.black});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
        decoration: BoxDecoration(
            color: cor, borderRadius: BorderRadius.circular(20)),
        child: Text(texto,
            style: TextStyle(
                color: tinta, fontSize: 15, fontWeight: FontWeight.w900)),
      );
}

/// Régua de [alvo] − 1 a [alvo] + 1 com a bolinha do [valor]; valor de fora
/// fica na ponta.
class ReguaAlvo extends StatelessWidget {
  final int alvo;
  final double valor;
  const ReguaAlvo({super.key, required this.alvo, required this.valor});

  @override
  Widget build(BuildContext context) => SizedBox(
        width: 250,
        height: 42,
        child: CustomPaint(
            painter: _PintorRegua(
                alvo, valor, DefaultTextStyle.of(context).style.fontFamily)),
      );
}

class _PintorRegua extends CustomPainter {
  final int alvo;
  final double valor;
  final String? fonte;
  const _PintorRegua(this.alvo, this.valor, this.fonte);

  @override
  void paint(Canvas c, Size s) {
    const y = 12.0;
    final traco = Paint()
      ..color = Colors.white60
      ..strokeWidth = 2.5
      ..strokeCap = StrokeCap.round;
    c.drawLine(const Offset(0, y), Offset(s.width, y), traco);
    for (var i = 0; i <= 8; i++) {
      final x = s.width * i / 8, h = i % 4 == 0 ? 8.0 : 4.0;
      c.drawLine(Offset(x, y - h), Offset(x, y + h), traco);
    }
    c.drawCircle(Offset(s.width / 2, y), 10, Paint()..color = ouroMesa);
    final x = s.width / 2 * (1 + (valor - alvo).clamp(-1.0, 1.0));
    c.drawCircle(Offset(x, y), 7, Paint()..color = Colors.white);
    c.drawCircle(Offset(x, y), 5, Paint()..color = const Color(0xFF3B82F6));
    for (var i = -1; i <= 1; i++) {
      final t = TextPainter(
        text: TextSpan(
            text: '${alvo + i}',
            style: TextStyle(
                color: Colors.white,
                fontFamily: fonte,
                fontSize: 15,
                fontWeight: i == 0 ? FontWeight.w900 : FontWeight.w400)),
        textDirection: TextDirection.ltr,
      )..layout();
      t.paint(c, Offset(s.width / 2 * (1 + i) - t.width / 2, 23));
    }
  }

  @override
  bool shouldRepaint(_PintorRegua o) => o.alvo != alvo || o.valor != valor;
}
