import 'package:flutter/material.dart';

/// Linha de botões compactos das telas do Go. O tema do app usa botões de
/// 48 px de altura e fonte 16, que ficam grandes demais ao lado do tabuleiro.
/// Só muda o tamanho: cores, formato e ícones continuam os do tema.
class BotoesGo extends StatelessWidget {
  final List<Widget> children;

  const BotoesGo({super.key, required this.children});

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final compacto = ButtonStyle(
      minimumSize: const WidgetStatePropertyAll(Size(0, 36)),
      padding: const WidgetStatePropertyAll(EdgeInsets.symmetric(horizontal: 14)),
      textStyle: const WidgetStatePropertyAll(
        TextStyle(fontSize: 13, fontWeight: FontWeight.w700, letterSpacing: 0.2),
      ),
      shape: WidgetStatePropertyAll(
        RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
    final filled = tema.filledButtonTheme.style?.merge(compacto) ?? compacto;
    final outlined = tema.outlinedButtonTheme.style?.merge(compacto) ?? compacto;
    return Theme(
      data: tema.copyWith(
        filledButtonTheme: FilledButtonThemeData(style: filled),
        outlinedButtonTheme: OutlinedButtonThemeData(style: outlined),
      ),
      child: Wrap(
        alignment: WrapAlignment.center,
        spacing: 8,
        runSpacing: 8,
        children: children,
      ),
    );
  }
}
