import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

// Peças do Tutorial "holofote na mesa" (Equation HL e Trilha): a barra das
// etapas, o balão branco com a frase do passo e os botões.

/// As etapas do tutorial: cheias as que passaram, parcial a de agora.
class BarraEtapas extends StatelessWidget {
  final List<String> nomes;

  /// Índice em [nomes]; antes da primeira ou depois da última também vale.
  final int etapa;

  /// Quanto da etapa atual já passou, de 0 a 1.
  final double parte;

  const BarraEtapas({
    super.key,
    required this.nomes,
    required this.etapa,
    required this.parte,
  });

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.fromLTRB(14, 6, 14, 8),
    child: Row(
      children: [
        for (final (i, nome) in nomes.indexed)
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 1.5),
              child: Column(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      minHeight: 6,
                      value: i < etapa
                          ? 1
                          : i == etapa
                          ? parte
                          : 0,
                      color: AppColors.accent,
                      backgroundColor: AppColors.border,
                    ),
                  ),
                  const SizedBox(height: 5),
                  SizedBox(
                    height: 17,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        nome,
                        style: TextStyle(
                          color: i == etapa ? AppColors.text : AppColors.dim,
                          fontSize: 13,
                          fontWeight: i == etapa
                              ? FontWeight.w900
                              : FontWeight.w500,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    ),
  );
}

/// O balão branco com a frase do passo, apontando para a mesa em cima dele.
class BalaoTutorial extends StatelessWidget {
  final String titulo, texto;

  /// Altura mínima do balão: a mesa não muda de tamanho a cada passo.
  final double alturaMinima;

  /// Retorno do último toque, embaixo do texto.
  final Widget? retorno;

  const BalaoTutorial({
    super.key,
    required this.titulo,
    required this.texto,
    this.alturaMinima = 106,
    this.retorno,
  });

  @override
  Widget build(BuildContext context) => Column(
    children: [
      CustomPaint(size: const Size(30, 12), painter: _Ponta()),
      Container(
        width: double.infinity,
        constraints: BoxConstraints(
          minHeight: alturaMinima,
          maxHeight: MediaQuery.sizeOf(context).height * .34,
        ),
        padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
          boxShadow: AppColors.sombraCartao,
        ),
        child: SingleChildScrollView(
          child: Column(
            children: [
              Text(
                titulo,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Color.lerp(AppColors.accent, Colors.black, .55),
                  fontSize: 22,
                  height: 1.25,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                texto,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Color(0xFF1D1E1C),
                  fontSize: 18,
                  height: 1.3,
                ),
              ),
              ?retorno,
            ],
          ),
        ),
      ),
    ],
  );
}

class _Ponta extends CustomPainter {
  @override
  void paint(Canvas c, Size s) => c.drawPath(
    Path()
      ..moveTo(s.width / 2, 0)
      ..lineTo(s.width, s.height)
      ..lineTo(0, s.height)
      ..close(),
    Paint()..color = Colors.white,
  );

  @override
  bool shouldRepaint(_Ponta o) => false;
}
