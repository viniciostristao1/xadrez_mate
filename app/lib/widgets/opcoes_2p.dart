import 'package:flutter/material.dart';

import '../screens/jogo_screen.dart';
import '../services/i18n.dart';
import '../theme/app_colors.dart';

/// Chaves de prefs das opções 2P (usadas na Jogar e na partida).
const kJogo2pOrientacaoKey = 'jogo2p_orientacao';
const kJogo2pTabuleiroKey = 'jogo2p_tabuleiro_grande';

/// Opções do modo dois jogadores (orientação das peças + tabuleiro grande).
///
/// Widget único usado na tela Jogar e no painel da partida em andamento,
/// para não duplicar lógica. Mesmas chaves de prefs, mesmos textos (S.*).
/// `compact: true` = versão enxuta para o bottom sheet da partida (baixo,
/// sem rolagem, tabuleiro continua visível atrás).
class OpcoesDoisJogadores extends StatelessWidget {
  final OrientacaoPecas orientacao;
  final bool tabuleiroGrande;
  final ValueChanged<OrientacaoPecas> onOrientacao;
  final ValueChanged<bool> onTabuleiro;
  final bool compact;

  const OpcoesDoisJogadores({
    super.key,
    required this.orientacao,
    required this.tabuleiroGrande,
    required this.onOrientacao,
    required this.onTabuleiro,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    final pad = compact ? 12.0 : 16.0;
    final gap = compact ? 6.0 : 12.0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          S.orientacaoPecas,
          style: TextStyle(
            color: AppColors.text,
            fontWeight: FontWeight.w800,
            fontSize: compact ? 13.5 : 15,
          ),
        ),
        SizedBox(height: compact ? 6 : 12),
        _OrientacaoTile(
          label: S.comoEsta,
          subtitle: S.comoEstaSub,
          selected: orientacao == OrientacaoPecas.comoEsta,
          onTap: () => onOrientacao(OrientacaoPecas.comoEsta),
          compact: compact,
        ),
        SizedBox(height: gap),
        _OrientacaoTile(
          label: S.viradasCadaJogador,
          subtitle: S.viradasCadaJogadorSub,
          selected: orientacao == OrientacaoPecas.viradas,
          onTap: () => onOrientacao(OrientacaoPecas.viradas),
          compact: compact,
        ),
        SizedBox(height: compact ? 8 : 12),
        Container(
          padding: EdgeInsets.all(pad),
          decoration: BoxDecoration(
            color: AppColors.surfaceAlt,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      S.tabuleiroGrande,
                      style: TextStyle(
                        color: AppColors.text,
                        fontWeight: FontWeight.w800,
                        fontSize: compact ? 13.5 : 15,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      S.tabuleiroGrandeSub,
                      style: TextStyle(
                          color: AppColors.dim,
                          fontSize: compact ? 11.5 : 12.5),
                    ),
                  ],
                ),
              ),
              Switch(
                value: tabuleiroGrande,
                onChanged: onTabuleiro,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _OrientacaoTile extends StatelessWidget {
  final String label;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;
  final bool compact;

  const _OrientacaoTile({
    required this.label,
    required this.subtitle,
    required this.selected,
    required this.onTap,
    this.compact = false,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Ink(
        padding: EdgeInsets.symmetric(
          horizontal: 12,
          vertical: compact ? 7 : 11,
        ),
        decoration: BoxDecoration(
          color: AppColors.surfaceAlt,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? AppColors.accent : AppColors.border,
            width: selected ? 2 : 1,
          ),
        ),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: TextStyle(
                      color: selected ? AppColors.accent : AppColors.text,
                      fontWeight: FontWeight.w800,
                      fontSize: compact ? 13 : 14,
                    ),
                  ),
                  const SizedBox(height: 1),
                  Text(
                    subtitle,
                    style: TextStyle(
                        color: AppColors.dim,
                        fontSize: compact ? 11 : 12),
                  ),
                ],
              ),
            ),
            if (selected)
              Icon(Icons.check_circle,
                  color: AppColors.accent, size: compact ? 20 : 22),
          ],
        ),
      ),
    );
  }
}
