import 'dart:math';

import 'package:flutter/material.dart';

// A mesa do Equation HL: feltro, placas dos jogadores, fichas e pote.

const _ouro = Color(0xFFE8C468);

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
                    color: _ouro, fontWeight: FontWeight.w900, fontSize: 19)),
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
                border: Border.all(color: _ouro, width: 1.4),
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
                          color: _ouro,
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
