import 'package:flutter/material.dart';

import '../services/i18n.dart';
import '../theme/app_colors.dart';
import 'perguntas_animadas.dart';

/// Um tema/tipo da 1ª pergunta (ex.: "Espeto", "Mate em 2").
class TemaNivelItem {
  /// Identificador entregue ao [TemaNivelScreen.onStart] (ex.: 'espeto').
  final String id;
  final String titulo;

  /// Legenda de UMA linha (em tela de 360 px cabem ~5 cartões só assim).
  final String subtitulo;
  final IconData? icone;
  final String? emoji;
  final Color cor;

  /// Quantos problemas existem neste tema no nível [level] (1..3).
  final int Function(int level) contagem;

  const TemaNivelItem({
    required this.id,
    required this.titulo,
    required this.subtitulo,
    this.icone,
    this.emoji,
    required this.cor,
    required this.contagem,
  }) : assert(icone != null || emoji != null);
}

/// Tela "tema → dificuldade" em formato de **uma pergunta por vez**, animada
/// (componentes de `perguntas_animadas.dart`). Usada por Mates, Tática e Defesa:
///
///   1. [perguntaTema] → um cartão por [TemaNivelItem]
///   2. "Qual a dificuldade?" → Fácil | Médio | Difícil (com a contagem de
///      problemas) — **escolher a dificuldade inicia** ([onStart]) e as
///      perguntas recomeçam do zero ao voltar.
///
/// [itens] e [legenda] são funções avaliadas a cada build (textos por idioma e
/// contagens do banco, que só existem depois do [onDbLoaded]).
class TemaNivelScreen extends StatefulWidget {
  /// Título da barra (ex.: "Tática").
  final String Function() titulo;
  final String Function() perguntaTema;
  final Future<void> Function() onDbLoaded;
  final List<TemaNivelItem> Function() itens;
  final void Function(TemaNivelItem item, int level) onStart;

  /// Linha pequena sob o progresso (ex.: "750 problemas"); null = nenhuma.
  final String Function()? legenda;

  /// Conteúdo fixo abaixo das perguntas (ex.: rating e evolução, em Mates).
  final Widget? rodape;

  const TemaNivelScreen({
    super.key,
    required this.titulo,
    required this.perguntaTema,
    required this.onDbLoaded,
    required this.itens,
    required this.onStart,
    this.legenda,
    this.rodape,
  });

  @override
  State<TemaNivelScreen> createState() => _TemaNivelScreenState();
}

class _TemaNivelScreenState extends State<TemaNivelScreen>
    with SingleTickerProviderStateMixin, PerguntasComPulso<TemaNivelScreen> {
  bool _loading = true;

  /// Item escolhido na 1ª pergunta.
  int _tema = 0;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    await widget.onDbLoaded();
    if (!mounted) return;
    setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: passo == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) voltarPasso();
      },
      child: Scaffold(
        appBar: AppBar(
          title: Text(widget.titulo()),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: voltarPasso,
          ),
        ),
        body: SafeArea(
          child: _loading
              ? const Center(child: CircularProgressIndicator())
              : _conteudo(),
        ),
      ),
    );
  }

  Widget _conteudo() {
    final itens = widget.itens();
    final item = itens[_tema.clamp(0, itens.length - 1)];
    final legenda = widget.legenda?.call();
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(20, 4, 20, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ProgressoPerguntas(passo: passo, total: 2),
          const SizedBox(height: 10),
          FichasResumo(fichas: [if (passo >= 1) item.titulo]),
          if (legenda != null)
            Text(
              legenda,
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.dim, fontSize: 12, height: 1.2),
            ),
          TrocaDePergunta(
            chave: passo,
            child: passo == 0 ? _perguntaTema(itens) : _perguntaNivel(item),
          ),
          if (widget.rodape != null) ...[
            const SizedBox(height: 22),
            widget.rodape!,
          ],
        ],
      ),
    );
  }

  Widget _perguntaTema(List<TemaNivelItem> itens) {
    return PerguntaAnimada(
      icone: Icons.extension_outlined,
      titulo: widget.perguntaTema(),
      filhos: [
        for (var i = 0; i < itens.length; i++)
          OpcaoNivel(
            icone: itens[i].icone,
            emoji: itens[i].emoji,
            titulo: itens[i].titulo,
            subtitulo: itens[i].subtitulo,
            cor: itens[i].cor,
            pulsando: escolhido == i,
            esmaecida: escolhido != null && escolhido != i,
            onTap: () => escolher(i, () {
              _tema = i;
              irPara(1);
            }),
          ),
      ],
    );
  }

  Widget _perguntaNivel(TemaNivelItem item) {
    final niveis = [
      (S.facil, Icons.sentiment_satisfied_alt, AppColors.ok),
      (S.medio, Icons.balance, AppColors.accent),
      (S.dificil, Icons.local_fire_department_outlined, AppColors.danger),
    ];
    return PerguntaAnimada(
      icone: Icons.bolt,
      titulo: S.perguntaDificuldade,
      filhos: [
        for (var i = 0; i < niveis.length; i++)
          OpcaoNivel(
            icone: niveis[i].$2,
            titulo: niveis[i].$1,
            subtitulo: '${item.contagem(i + 1)} '
                '${S.problemas(item.contagem(i + 1))}',
            cor: niveis[i].$3,
            pulsando: escolhido == i,
            esmaecida: escolhido != null && escolhido != i,
            onTap: () => escolher(i, () {
              widget.onStart(item, i + 1);
              // Ao voltar do problema, recomeça as perguntas do zero.
              irPara(0);
            }),
          ),
      ],
    );
  }
}
