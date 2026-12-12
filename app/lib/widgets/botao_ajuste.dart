import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Botão de ajuste: mostra o valor atual (ex.: "Nível  Amador ▾"); tocar abre
/// a lista para trocar.
class BotaoAjuste extends StatelessWidget {
  final String rotulo;
  final String valor;
  final Color cor;
  final VoidCallback onTap;

  const BotaoAjuste({
    super.key,
    required this.rotulo,
    required this.valor,
    required this.cor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surfaceAlt,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(rotulo,
                        style: TextStyle(color: AppColors.dim, fontSize: 11.5)),
                    const SizedBox(height: 2),
                    Text(valor,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            color: cor,
                            fontWeight: FontWeight.w900,
                            fontSize: 16)),
                  ],
                ),
              ),
              Icon(Icons.expand_more, color: AppColors.dim),
            ],
          ),
        ),
      ),
    );
  }
}
