import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../widgets/perguntas_animadas.dart';

/// Fundamentos das aberturas, uma página por vez (mesmo formato das lições):
/// título, texto e Voltar/Próximo, sem precisar rolar a tela.
class AberturasFundamentosScreen extends StatefulWidget {
  const AberturasFundamentosScreen({super.key});

  @override
  State<AberturasFundamentosScreen> createState() =>
      _AberturasFundamentosScreenState();
}

class _AberturasFundamentosScreenState
    extends State<AberturasFundamentosScreen> {
  int _pagina = 0;

  static const _paginas = <_Pagina>[
    _Pagina(
      titulo: '1. Centro',
      texto: 'Ocupe ou controle o centro (e4/d4, e5/d5). Libera bispos e dama e dá espaço.',
    ),
    _Pagina(
      titulo: '2. Desenvolvimento',
      texto: 'Desenvolva cavalos e bispos cedo, cada peça uma vez antes de repetir.',
    ),
    _Pagina(
      titulo: '3. Rei seguro',
      texto: 'Tire o rei do centro: roque curto normalmente em 5-7 lances.',
    ),
    _Pagina(
      titulo: '4. Não mova sem propósito',
      texto: 'Cada lance deve desenvolver, controlar centro ou garantir segurança. Evite mover mesma peça sem necessidade.',
    ),
    _Pagina(
      titulo: '❌ 5 Erros da abertura',
      bullets: [
        'Mover a mesma peça várias vezes sem necessidade',
        'Tirar a dama cedo (vira alvo)',
        'Ignorar o centro',
        'Deixar o rei no centro quando deveria rocar',
        'Fazer muitos peões (a3/h3) sem desenvolver',
      ],
    ),
    _Pagina(
      titulo: 'Quando acaba?',
      texto: '“A abertura está terminando quando os objetivos foram cumpridos e a posição pede um plano de meio-jogo.” Indicadores: peças relevantes desenvolvidas, rei seguro, centro definido, dama quando necessário, torres próximas de se conectar. Em iniciantes ~8-12 lances, sem número fixo.',
      rodape: 'Visual: Abertura → Transição → Meio-jogo. A transição é definida por conteúdo, não por detecção automática.',
    ),
  ];

  bool get _ultima => _pagina == _paginas.length - 1;

  void _proxima() {
    if (_ultima) {
      Navigator.of(context).pop();
      return;
    }
    setState(() => _pagina++);
  }

  void _anterior() {
    if (_pagina == 0) return;
    setState(() => _pagina--);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Fundamentos'),
        actions: [
          Center(
            child: Padding(
              padding: const EdgeInsets.only(right: 12),
              child: Text(
                '${_pagina + 1}/${_paginas.length}',
                style: TextStyle(color: AppColors.dim),
              ),
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(
                child: TrocaDePergunta(
                  chave: _pagina,
                  child: Align(
                    alignment: Alignment.topLeft,
                    child: _PaginaView(pagina: _paginas[_pagina]),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: _pagina > 0 ? _anterior : null,
                      child: const Text('Voltar'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: _proxima,
                      child: Text(_ultima ? 'Concluído ✓' : 'Próximo'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Pagina {
  final String titulo;
  final String? texto;
  final List<String> bullets;
  final String? rodape;

  const _Pagina({
    required this.titulo,
    this.texto,
    this.bullets = const [],
    this.rodape,
  });
}

class _PaginaView extends StatelessWidget {
  final _Pagina pagina;
  const _PaginaView({required this.pagina});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          pagina.titulo,
          style: TextStyle(
            color: AppColors.text,
            fontWeight: FontWeight.w900,
            fontSize: 20,
          ),
        ),
        if (pagina.texto != null) ...[
          const SizedBox(height: 10),
          Text(
            pagina.texto!,
            style: TextStyle(color: AppColors.dim, fontSize: 15, height: 1.35),
          ),
        ],
        if (pagina.bullets.isNotEmpty) ...[
          const SizedBox(height: 10),
          for (final b in pagina.bullets)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                '• $b',
                style: TextStyle(color: AppColors.dim, fontSize: 15, height: 1.35),
              ),
            ),
        ],
        if (pagina.rodape != null) ...[
          const SizedBox(height: 10),
          Text(
            pagina.rodape!,
            style: TextStyle(color: AppColors.faint, fontSize: 13),
          ),
        ],
      ],
    );
  }
}
