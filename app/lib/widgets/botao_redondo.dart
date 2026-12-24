import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Como o ícone aparece. [apagado] é o botão que não vale agora: ele fica no
/// lugar, sem sumir, e pode ter toque para explicar o que falta. [ligado] é a
/// opção de liga e desliga que está valendo.
enum TomBotao { normal, destaque, suave, certo, ligado, apagado }

/// Botão redondo das telas de jogo. O nome aparece ao segurar e vale para o
/// leitor de tela; com [legenda], fica também escrito embaixo.
class BotaoRedondo extends StatelessWidget {
  final IconData icone;
  final String nome;
  final TomBotao tom;
  final VoidCallback? onTap;

  /// Número no canto (dicas já usadas); 0 esconde.
  final int selo;

  final String? legenda;

  const BotaoRedondo({
    super.key,
    required this.icone,
    required this.nome,
    required this.onTap,
    this.tom = TomBotao.normal,
    this.selo = 0,
    this.legenda,
  });

  Color get _cor => switch (tom) {
    TomBotao.normal => AppColors.onBotao,
    TomBotao.destaque || TomBotao.ligado => AppColors.botaoDestaque,
    TomBotao.suave => Color.lerp(AppColors.onBotao, AppColors.botao, .4)!,
    // o verde do tema claro é escuro demais para o botão preto
    TomBotao.certo =>
      AppColors.brilho == Brightness.light
          ? const Color(0xFF8FD9A8)
          : AppColors.ok,
    TomBotao.apagado => AppColors.faint,
  };

  @override
  Widget build(BuildContext context) {
    final ligado = tom == TomBotao.ligado;
    final botao = Tooltip(
      message: nome,
      child: Material(
        color: tom == TomBotao.apagado
            ? AppColors.surface
            : ligado
            ? Color.alphaBlend(
                AppColors.accent.withValues(alpha: .18),
                AppColors.botao,
              )
            : AppColors.botao,
        shape: CircleBorder(
          side: ligado
              ? BorderSide(color: AppColors.accent, width: 1.6)
              : BorderSide(color: AppColors.border),
        ),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox.square(
            dimension: 54,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Icon(icone, color: _cor, size: 26),
                if (selo > 0)
                  Positioned(
                    right: 7,
                    top: 7,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 5,
                        vertical: 1,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.accent,
                        shape: BoxShape.circle,
                      ),
                      child: Text(
                        '$selo',
                        style: TextStyle(
                          color: AppColors.onAccent,
                          fontSize: 10,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
    if (legenda == null) return botao;
    // o nome embaixo também é tocável
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      excludeFromSemantics: true,
      onTap: onTap,
      child: SizedBox(
        width: 64,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            botao,
            const SizedBox(height: 3),
            ExcludeSemantics(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  legenda!,
                  style: TextStyle(
                    color: tom == TomBotao.apagado
                        ? AppColors.faint
                        : ligado
                        ? AppColors.accent
                        : AppColors.dim,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
