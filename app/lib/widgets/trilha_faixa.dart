import 'dart:math';

import 'package:flutter/material.dart';

import '../engine/trilha.dart';
import '../theme/app_colors.dart';

/// A peça desenhada em miniatura.
class PecaTrilha extends StatelessWidget {
  final CorTrilha cor;
  final double tamanho;
  const PecaTrilha(this.cor, {super.key, this.tamanho = 18});

  @override
  Widget build(BuildContext context) => Container(
    width: tamanho,
    height: tamanho,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      // a preta é um pouco mais clara que no tabuleiro: em miniatura, no tema
      // escuro, ela parecia um círculo vazio
      color: cor == CorTrilha.preto
          ? Color.lerp(AppColors.trilhaPreta, Colors.white, .16)
          : AppColors.trilhaBranca,
      // contorno para a preta não sumir no tema escuro, nem a branca no claro
      border: Border.all(color: AppColors.dim, width: 1),
    ),
  );
}

/// A faixa de um jogador: a cor, o nome, as rodadas que venceu e as peças que
/// faltam pôr ou, depois, quantas ele ainda tem.
class FaixaTrilha extends StatelessWidget {
  static double altura(BuildContext context) =>
      MediaQuery.textScalerOf(context).scale(34).clamp(34, 46);

  final String nome;
  final CorTrilha cor;
  final PosicaoTrilha pos;
  final bool vez;
  final int vitorias;

  /// Rodadas para vencer; 1 esconde os troféus.
  final int meta;

  const FaixaTrilha({
    super.key,
    required this.nome,
    required this.cor,
    required this.pos,
    this.vez = false,
    this.vitorias = 0,
    this.meta = 1,
  });

  @override
  Widget build(BuildContext context) {
    final mao = pos.mao(cor), pecas = pos.vivas(cor);
    final voa = pos.podeVoar(cor);
    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      height: altura(context),
      padding: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        color: vez
            ? Color.alphaBlend(
                AppColors.accent.withValues(alpha: .16),
                AppColors.surfaceAlt,
              )
            : AppColors.surfaceAlt,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: vez ? AppColors.accent : AppColors.border,
          width: 1.4,
        ),
      ),
      child: Row(
        children: [
          PecaTrilha(cor),
          const SizedBox(width: 8),
          Expanded(
            child: Align(
              alignment: Alignment.centerLeft,
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  children: [
                    Text(
                      nome,
                      style: TextStyle(
                        color: AppColors.text,
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    if (meta > 1) ...[
                      const SizedBox(width: 8),
                      for (var i = 0; i < meta; i++)
                        Icon(
                          i < vitorias
                              ? Icons.emoji_events
                              : Icons.emoji_events_outlined,
                          size: 17,
                          color: i < vitorias
                              ? AppColors.accent
                              : AppColors.faint,
                        ),
                    ],
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerRight,
              child: mao > 0
                  ? Semantics(
                      label: 'faltam pôr $mao',
                      child: Row(
                        children: [
                          for (var i = 0; i < mao; i++)
                            Padding(
                              padding: const EdgeInsets.only(left: 2),
                              child: PecaTrilha(cor, tamanho: 13),
                            ),
                        ],
                      ),
                    )
                  : Text(
                      '$pecas ${pecas == 1 ? 'peça' : 'peças'}'
                      '${voa ? ' · pode voar' : ''}',
                      style: TextStyle(
                        color: voa ? AppColors.accent : AppColors.dim,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }
}

/// O tabuleiro com a faixa de cada jogador encostada nele, do maior tamanho que
/// couber.
class MesaTrilha extends StatelessWidget {
  final Widget cima, tabuleiro, baixo;
  const MesaTrilha({
    super.key,
    required this.cima,
    required this.tabuleiro,
    required this.baixo,
  });

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, c) {
      const vao = 5.0;
      final faixas = 2 * (FaixaTrilha.altura(context) + vao);
      final lado = min(c.maxWidth, max(0.0, c.maxHeight - faixas));
      return Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          cima,
          const SizedBox(height: vao),
          SizedBox.square(dimension: lado, child: tabuleiro),
          const SizedBox(height: vao),
          baixo,
        ],
      );
    },
  );
}

/// O que vai no vão do meio do tabuleiro: um texto curto ou um ícone.
class CentroTrilha extends StatelessWidget {
  final Object conteudo;

  /// Letra miúda embaixo ("jogadas").
  final String? rotulo;

  const CentroTrilha(this.conteudo, {super.key, this.rotulo});

  static const _cor = AppColors.goTinta;

  @override
  Widget build(BuildContext context) => MediaQuery.withNoTextScaling(
    child: FittedBox(
      fit: BoxFit.scaleDown,
      // da cor do tabuleiro: o arco de quem voa passa por trás, não por cima
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 3),
        decoration: BoxDecoration(
          color: AppColors.goMadeira,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            conteudo is IconData
                ? Icon(conteudo as IconData, color: _cor, size: 40)
                : Text(
                    '$conteudo',
                    style: const TextStyle(
                      color: _cor,
                      fontSize: 30,
                      height: 1,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
            if (rotulo != null)
              Text(
                rotulo!,
                style: const TextStyle(
                  color: _cor,
                  fontSize: 11,
                  height: 1.3,
                  fontWeight: FontWeight.w800,
                ),
              ),
          ],
        ),
      ),
    ),
  );
}
