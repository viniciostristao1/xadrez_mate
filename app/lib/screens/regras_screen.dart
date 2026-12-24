import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/app_colors.dart';

/// Mostra um regulamento em texto. O arquivo em `assets/` é a fonte única das
/// regras de cada jogo: `equacao_regras.md` e `trilha_regras.md`.
class RegrasScreen extends StatefulWidget {
  final String arquivo;
  const RegrasScreen({super.key, required this.arquivo});

  @override
  State<RegrasScreen> createState() => _RegrasScreenState();
}

class _RegrasScreenState extends State<RegrasScreen> {
  late final Future<String> _texto = rootBundle.loadString(widget.arquivo);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Regras')),
      body: FutureBuilder<String>(
        future: _texto,
        builder: (context, s) => ListView(
          padding: const EdgeInsets.fromLTRB(18, 8, 18, 24),
          children: [
            for (final l in (s.data ?? '').split('\n'))
              if (l.startsWith('## '))
                Padding(
                  padding: const EdgeInsets.only(top: 16, bottom: 6),
                  child: Text(l.substring(3),
                      style: TextStyle(
                          color: AppColors.accent,
                          fontSize: 17,
                          fontWeight: FontWeight.w900)),
                )
              else if (l.isNotEmpty && !l.startsWith('# '))
                Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Text(
                    // itens já numerados dispensam o marcador
                    l.startsWith('- ')
                        ? (RegExp(r'^- \d').hasMatch(l)
                            ? l.substring(2)
                            : '•  ${l.substring(2)}')
                        : l,
                    style: TextStyle(
                        color: AppColors.text, fontSize: 14, height: 1.35),
                  ),
                ),
          ],
        ),
      ),
    );
  }
}
