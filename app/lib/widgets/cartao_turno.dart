import 'package:flutter/material.dart';

import '../services/i18n.dart';
import '../theme/app_colors.dart';

/// Cabeçalho do problema (layout "cartão único"): linha fina com o número e
/// o nível, "Brancas jogam" em destaque, o lance atual e as barrinhas de
/// progresso; a peça da cor que joga fica à direita.
class CartaoTurno extends StatelessWidget {
  /// Ex.: "Problema 226 · Médio".
  final String legenda;

  /// Texto grande (quem joga, ou "Resolvido", ou o título do mate surpresa).
  final String titulo;

  /// Ex.: "lance 1 de 2"; null esconde.
  final String? lance;
  final bool brancasJogam;

  /// Total de lances e quantos já foram feitos (barrinhas); 0 = sem barrinhas.
  final int total;
  final int feitos;
  final bool resolvido;

  /// Mate surpresa: sem peça nem barrinhas.
  final bool surpresa;

  const CartaoTurno({
    super.key,
    required this.legenda,
    required this.titulo,
    required this.brancasJogam,
    this.lance,
    this.total = 0,
    this.feitos = 0,
    this.resolvido = false,
    this.surpresa = false,
  });

  @override
  Widget build(BuildContext context) {
    final cor = resolvido ? AppColors.ok : AppColors.accent;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 250),
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 12, 14, 12),
      decoration: BoxDecoration(
        color: cor.withValues(alpha: 0.14),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: cor, width: 1.6),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  legenda,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: AppColors.dim,
                    fontWeight: FontWeight.w300,
                    fontSize: 14,
                    letterSpacing: 0.3,
                  ),
                ),
                const SizedBox(height: 3),
                Row(
                  children: [
                    if (resolvido) ...[
                      Icon(Icons.check_circle, size: 22, color: AppColors.ok),
                      const SizedBox(width: 7),
                    ],
                    Flexible(
                      child: Text(
                        titulo,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: resolvido ? AppColors.ok : AppColors.text,
                          fontWeight: FontWeight.w800,
                          fontSize: 22,
                        ),
                      ),
                    ),
                  ],
                ),
                if (total > 0) ...[
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      for (var i = 0; i < total; i++)
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 350),
                          curve: Curves.easeOut,
                          margin: const EdgeInsets.only(right: 6),
                          width: 30,
                          height: 6,
                          decoration: BoxDecoration(
                            color: i < feitos ? cor : AppColors.border,
                            borderRadius: BorderRadius.circular(3),
                          ),
                        ),
                      if (lance != null && !resolvido) ...[
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            lance!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: AppColors.dim,
                              fontWeight: FontWeight.w500,
                              fontSize: 13,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ],
              ],
            ),
          ),
          if (!surpresa && !resolvido) ...[
            const SizedBox(width: 10),
            Semantics(
              label: brancasJogam ? S.brancasJogam : S.pretasJogam,
              child: Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: brancasJogam ? Colors.white : Colors.black,
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: brancasJogam ? const Color(0xFF9AA3AE) : Colors.white,
                    width: 2,
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
