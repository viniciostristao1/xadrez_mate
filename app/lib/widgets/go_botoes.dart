import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Linha de botões das telas do Go. Com [altura] nula, usa o tema do app
/// (botões de 48 px). Com [altura], os botões ficam nessa altura, com as
/// mesmas cores e formato do tema do app; só o tamanho muda.
class BotoesGo extends StatelessWidget {
  final double? altura;
  final List<Widget> children;

  const BotoesGo({super.key, this.altura, required this.children});

  @override
  Widget build(BuildContext context) {
    final wrap = Wrap(
      alignment: WrapAlignment.center,
      spacing: 8,
      runSpacing: 8,
      children: children,
    );
    final h = altura;
    if (h == null) return wrap;

    final tema = Theme.of(context);
    return Theme(
      data: tema.copyWith(
        filledButtonTheme: FilledButtonThemeData(style: _preenchido(h)),
        outlinedButtonTheme: OutlinedButtonThemeData(style: _vazado(h)),
      ),
      child: wrap,
    );
  }

  // Mesmas cores do AppTheme (botão principal âmbar, texto preto).
  static ButtonStyle _preenchido(double h) => FilledButton.styleFrom(
        backgroundColor: AppColors.accent,
        foregroundColor: Colors.black,
        minimumSize: Size(64, h),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, letterSpacing: 0.2),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      );

  static ButtonStyle _vazado(double h) => OutlinedButton.styleFrom(
        foregroundColor: AppColors.text,
        side: BorderSide(color: AppColors.border),
        minimumSize: Size(64, h),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        padding: const EdgeInsets.symmetric(horizontal: 14),
        textStyle: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700, letterSpacing: 0.2),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      );
}
