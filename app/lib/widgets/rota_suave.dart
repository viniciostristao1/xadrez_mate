import 'package:flutter/material.dart';

/// Rota com fade + leve subida (substitui `MaterialPageRoute` em todo o app).
Route<T> rotaSuave<T>({required WidgetBuilder builder}) {
  return PageRouteBuilder<T>(
    transitionDuration: const Duration(milliseconds: 280),
    reverseTransitionDuration: const Duration(milliseconds: 220),
    pageBuilder: (context, _, _) => builder(context),
    transitionsBuilder: (context, anim, sec, child) {
      final curva = CurvedAnimation(parent: anim, curve: Curves.easeOutCubic);
      return FadeTransition(
        opacity: curva,
        child: SlideTransition(
          position: Tween<Offset>(begin: const Offset(0, 0.04), end: Offset.zero)
              .animate(curva),
          child: child,
        ),
      );
    },
  );
}
