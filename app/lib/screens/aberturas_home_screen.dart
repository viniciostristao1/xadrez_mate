import 'package:flutter/material.dart';

import '../data/aberturas_db.dart';
import '../models/abertura.dart';
import '../services/i18n.dart';
import '../theme/app_colors.dart';
import '../widgets/perguntas_animadas.dart';
import 'abertura_lesson_screen.dart';
import 'aberturas_fundamentos_screen.dart';

/// Página de ABERTURAS em **perguntas, uma por vez**, animadas:
///
///   1. O que você quer estudar? → Fundamentos | Aberturas
///      (Fundamentos abre a página de fundamentos e as perguntas recomeçam)
///   2. Qual tipo de abertura? → Brancas | Pretas vs 1.e4 | Pretas vs 1.d4 | Flanco
///   3. Qual abertura? → as lições do tipo (as sem conteúdo ficam "em breve");
///      escolher uma abre a lição e, ao voltar, a lista continua nesta pergunta
///      (dá para estudar várias seguidas).
class AberturasHomeScreen extends StatefulWidget {
  const AberturasHomeScreen({super.key});

  @override
  State<AberturasHomeScreen> createState() => _AberturasHomeScreenState();
}

class _AberturasHomeScreenState extends State<AberturasHomeScreen>
    with SingleTickerProviderStateMixin, PerguntasComPulso<AberturasHomeScreen> {
  /// Tipo escolhido na 2ª pergunta.
  AberturaCor _cor = AberturaCor.brancas;

  static const _tipos = [
    (AberturaCor.brancas, 'Brancas', '♔'),
    (AberturaCor.pretasVsE4, 'Pretas vs 1.e4', '♚'),
    (AberturaCor.pretasVsD4, 'Pretas vs 1.d4', '♚'),
    (AberturaCor.flanco, 'Flanco', '♞'),
  ];

  String _rotuloDe(AberturaCor c) => _tipos.firstWhere((t) => t.$1 == c).$2;

  static String _nAberturas(int n) => n == 1 ? '1 abertura' : '$n aberturas';

  void _abrir(Widget tela) =>
      Navigator.of(context).push(MaterialPageRoute(builder: (_) => tela));

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: passo == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) voltarPasso();
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Aberturas'),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: voltarPasso,
          ),
        ),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ProgressoPerguntas(passo: passo, total: 3),
                const SizedBox(height: 10),
                FichasResumo(fichas: [
                  if (passo >= 1) 'Aberturas',
                  if (passo >= 2) _rotuloDe(_cor),
                ]),
                TrocaDePergunta(
                  chave: passo,
                  child: switch (passo) {
                    0 => _perguntaEstudar(),
                    1 => _perguntaTipo(),
                    _ => _perguntaAbertura(),
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _perguntaEstudar() {
    final total = AberturasDb.instance.todas.length;
    return PerguntaAnimada(
      icone: Icons.menu_book_outlined,
      titulo: S.perguntaEstudarAbertura,
      filhos: [
        OpcaoGrande(
          icone: Icons.foundation,
          titulo: 'Fundamentos',
          subtitulo: 'Centro · Desenvolvimento · Rei seguro · 5 erros',
          cor: AppColors.accent,
          pulsando: escolhido == 0,
          esmaecida: escolhido != null && escolhido != 0,
          onTap: () => escolher(0, () {
            _abrir(const AberturasFundamentosScreen());
            irPara(0);
          }),
        ),
        OpcaoGrande(
          icone: Icons.account_tree_outlined,
          titulo: 'Aberturas',
          subtitulo: _nAberturas(total),
          cor: AppColors.accent,
          pulsando: escolhido == 1,
          esmaecida: escolhido != null && escolhido != 1,
          onTap: () => escolher(1, () => irPara(1)),
        ),
      ],
    );
  }

  Widget _perguntaTipo() {
    final db = AberturasDb.instance;
    return PerguntaAnimada(
      icone: Icons.flag_outlined,
      titulo: S.perguntaTipoAbertura,
      filhos: [
        for (var i = 0; i < _tipos.length; i++)
          OpcaoNivel(
            emoji: _tipos[i].$3,
            titulo: _tipos[i].$2,
            subtitulo: _nAberturas(db.porCor(_tipos[i].$1).length),
            cor: AppColors.accent,
            pulsando: escolhido == i,
            esmaecida: escolhido != null && escolhido != i,
            onTap: () => escolher(i, () {
              _cor = _tipos[i].$1;
              irPara(2);
            }),
          ),
      ],
    );
  }

  Widget _perguntaAbertura() {
    final lista = AberturasDb.instance.porCor(_cor);
    return PerguntaAnimada(
      icone: Icons.school_outlined,
      titulo: S.perguntaAbertura,
      filhos: [
        for (var i = 0; i < lista.length; i++)
          _cartaoAbertura(i, lista[i]),
      ],
    );
  }

  Widget _cartaoAbertura(int i, Abertura a) {
    final pronta = a.steps.isNotEmpty;
    return OpcaoNivel(
      icone: pronta ? Icons.play_arrow_rounded : Icons.hourglass_empty,
      titulo: '${a.nome} (${a.eco})',
      subtitulo: pronta ? a.descricaoCurta : '${a.descricaoCurta} · em breve',
      cor: AppColors.accent,
      pulsando: escolhido == i,
      esmaecida: escolhido != null && escolhido != i,
      // Sem conteúdo ainda: cartão desativado ("em breve").
      onTap: pronta
          ? () => escolher(i, () {
                _abrir(AberturaLessonScreen(abertura: a));
                // Ao voltar da lição, a lista do tipo continua à mostra.
                irPara(2);
              })
          : null,
    );
  }
}
