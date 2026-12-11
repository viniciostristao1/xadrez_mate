import 'package:flutter/material.dart';
import '../widgets/rota_suave.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/go_licoes.dart';
import '../engine/go.dart';
import '../theme/app_colors.dart';
import '../widgets/perguntas_animadas.dart';
import 'go_jogo_screen.dart';
import 'go_tutorial_screen.dart';

/// Entrada do Go em formato de perguntas, uma por vez (como a tela Jogar).
/// A tela inicial já pergunta o modo (aprender ou jogar livre) e abre esta tela
/// no passo 1; a pergunta 1 abaixo só aparece se a tela for aberta sem modo.
///
///   1. O que quer fazer? → Aprender o Go | Jogar livre (sem atalho da home)
///   2a. (aprender) Qual lição? → 14 lições animadas; as concluídas ganham ✓
///   2b. (jogar) Com quem? → Contra o rival | Dois jogadores
///   3. (contra o rival) Qual nível? → Iniciante | Intermediário | Avançado
///   4. (jogar) Qual tabuleiro? → 9×9 | 13×13 | 19×19
///   5. (contra o rival) Com qual cor? → Pretas | Brancas
class GoHomeScreen extends StatefulWidget {
  /// Atalho vindo da home: true = pula direto para as lições; false = pula
  /// para o jogo livre; null = começa na 1ª pergunta.
  final bool? aprender;

  const GoHomeScreen({super.key, this.aprender});

  @override
  State<GoHomeScreen> createState() => _GoHomeScreenState();
}

class _GoHomeScreenState extends State<GoHomeScreen>
    with SingleTickerProviderStateMixin, PerguntasComPulso<GoHomeScreen> {
  static const _kConcluidas = 'go_licoes_concluidas';

  /// null = ainda na 1ª pergunta; true = aprender; false = jogar livre.
  bool? _aprender;
  bool _contraRival = true;
  int _nivel = 1;
  int _tamanho = 9;
  CorGo _cor = CorGo.preto;
  Set<String> _concluidas = {};

  /// Um ícone por lição, na mesma ordem de [licoesGo].
  static const _icones = <IconData>[
    Icons.grid_4x4,
    Icons.swap_horiz,
    Icons.linear_scale,
    Icons.hub_outlined,
    Icons.delete_outline,
    Icons.layers_clear_outlined,
    Icons.block,
    Icons.radio_button_unchecked,
    Icons.loop,
    Icons.flag_outlined,
    Icons.emoji_events_outlined,
    Icons.directions_run,
    Icons.link,
    Icons.call_split,
  ];

  static const _niveisRival = ['Iniciante', 'Intermediário', 'Avançado'];

  /// Perguntas do caminho atual (aprender = 2, rival = 5, 2 jogadores = 3).
  int get _total {
    if (_aprender == null) return 1;
    if (_aprender!) return 2;
    return _contraRival ? 5 : 3;
  }

  @override
  void initState() {
    super.initState();
    if (widget.aprender != null) {
      _aprender = widget.aprender;
      passo = 1;
    }
    _carregar();
  }

  Future<void> _carregar() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final lidas = prefs.getStringList(_kConcluidas) ?? const [];
      if (!mounted) return;
      setState(() => _concluidas = lidas.toSet());
    } catch (_) {
      // sem preferências (ex.: modo privado): as lições funcionam igual
    }
  }

  Future<void> _marcarConcluida(String id) async {
    setState(() => _concluidas = {..._concluidas, id});
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setStringList(_kConcluidas, _concluidas.toList());
    } catch (_) {
      // a marca some ao fechar o app; sem prejuízo para o aluno
    }
  }

  void _abrirLicao(LicaoGo licao) {
    Navigator.of(context)
        .push(rotaSuave(
          builder: (_) => GoTutorialScreen(
            licao: licao,
            onConcluida: () => _marcarConcluida(licao.id),
          ),
        ))
        .then((_) {
      if (mounted) irPara(1);
    });
  }

  void _abrirJogo() {
    Navigator.of(context)
        .push(rotaSuave(
          builder: (_) => GoJogoScreen(
            tamanho: _tamanho,
            contraRival: _contraRival,
            corHumana: _cor,
            nivelRival: _nivel,
          ),
        ))
        .then((_) {
      if (mounted) irPara(0);
    });
  }

  /// Veio da tela inicial (o modo já foi escolhido lá): a 1ª tela deste
  /// caminho volta para a home, sem reabrir a pergunta de modo.
  bool get _voltaAoMenu => widget.aprender != null && passo == 1;

  void _voltar() {
    if (_voltaAoMenu) {
      Navigator.of(context).pop();
      return;
    }
    voltarPasso();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: passo == 0 || _voltaAoMenu,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _voltar();
      },
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Go'),
          leading: IconButton(
            icon: const Icon(Icons.arrow_back),
            onPressed: _voltar,
          ),
        ),
        body: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ProgressoPerguntas(passo: passo, total: _total),
                const SizedBox(height: 10),
                FichasResumo(fichas: _fichas()),
                TrocaDePergunta(
                  chave: '$passo-${_aprender ?? 'x'}-$_contraRival',
                  child: _perguntaAtual(),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  List<String> _fichas() => [
        if (passo >= 1)
          _aprender == true ? 'Aprender o Go' : 'Jogar livre',
        if (passo >= 2 && _aprender == false)
          _contraRival ? 'Contra o rival' : 'Dois jogadores',
        if (passo >= 3 && _aprender == false && _contraRival)
          _niveisRival[_nivel - 1],
        if (_aprender == false && passo >= (_contraRival ? 4 : 3))
          '$_tamanho×$_tamanho',
      ];

  Widget _perguntaAtual() {
    if (passo == 0) {
      return PerguntaAnimada(
        icone: Icons.grid_on,
        titulo: 'O que você quer fazer?',
        filhos: [
          OpcaoGrande(
            icone: Icons.school_outlined,
            titulo: 'Aprender o Go',
            subtitulo: 'Tutorial animado, com balões de dica',
            cor: AppColors.accent,
            pulsando: escolhido == 0,
            esmaecida: escolhido != null && escolhido != 0,
            onTap: () => escolher(0, () {
              _aprender = true;
              irPara(1);
            }),
          ),
          OpcaoGrande(
            icone: Icons.sports_esports_outlined,
            titulo: 'Jogar livre',
            subtitulo: 'Contra o rival ou com alguém do lado',
            cor: AppColors.accent,
            pulsando: escolhido == 1,
            esmaecida: escolhido != null && escolhido != 1,
            onTap: () => escolher(1, () {
              _aprender = false;
              irPara(1);
            }),
          ),
        ],
      );
    }
    if (_aprender == true) return _perguntaLicao();
    final rival = _contraRival;
    return switch (passo) {
      1 => _perguntaComQuem(),
      2 when rival => _perguntaNivel(),
      2 => _perguntaTamanho(),
      3 when rival => _perguntaTamanho(),
      _ => _perguntaCor(),
    };
  }

  Widget _perguntaLicao() {
    return PerguntaAnimada(
      icone: Icons.menu_book_outlined,
      titulo: 'Qual lição?',
      filhos: [
        for (var i = 0; i < licoesGo.length; i++)
          OpcaoNivel(
            icone: _icones[i % _icones.length],
            titulo: '${i + 1}. ${licoesGo[i].titulo}',
            subtitulo: _concluidas.contains(licoesGo[i].id)
                ? '✓ Concluída · ${licoesGo[i].resumo}'
                : licoesGo[i].resumo,
            cor: Color.lerp(AppColors.ok, AppColors.accent, i / (licoesGo.length - 1))!,
            pulsando: escolhido == i,
            esmaecida: escolhido != null && escolhido != i,
            onTap: () => escolher(i, () => _abrirLicao(licoesGo[i])),
          ),
      ],
    );
  }

  Widget _perguntaComQuem() {
    return PerguntaAnimada(
      icone: Icons.people_outline,
      titulo: 'Com quem jogar?',
      filhos: [
        OpcaoGrande(
          icone: Icons.smart_toy_outlined,
          titulo: 'Contra o rival',
          subtitulo: 'Um adversário simples, para treinar',
          cor: AppColors.accent,
          pulsando: escolhido == 0,
          esmaecida: escolhido != null && escolhido != 0,
          onTap: () => escolher(0, () {
            _contraRival = true;
            irPara(2);
          }),
        ),
        OpcaoGrande(
          icone: Icons.group_outlined,
          titulo: 'Dois jogadores',
          subtitulo: 'Revezando no mesmo aparelho',
          cor: AppColors.accent,
          pulsando: escolhido == 1,
          esmaecida: escolhido != null && escolhido != 1,
          onTap: () => escolher(1, () {
            _contraRival = false;
            irPara(2);
          }),
        ),
      ],
    );
  }

  Widget _perguntaNivel() {
    const subs = [
      'Às vezes captura, sem plano',
      'Pensa no placar, um lance à frente',
      'Sempre o lance que mais ganha pontos',
    ];
    final cores = [AppColors.ok, AppColors.accent, AppColors.danger];
    return PerguntaAnimada(
      icone: Icons.signal_cellular_alt,
      titulo: 'Qual nível do rival?',
      filhos: [
        for (var i = 0; i < _niveisRival.length; i++)
          OpcaoNivel(
            icone: Icons.smart_toy_outlined,
            titulo: _niveisRival[i],
            subtitulo: subs[i],
            cor: cores[i],
            pulsando: escolhido == i,
            esmaecida: escolhido != null && escolhido != i,
            onTap: () => escolher(i, () {
              _nivel = i + 1;
              irPara(3);
            }),
          ),
      ],
    );
  }

  Widget _perguntaTamanho() {
    const tamanhos = [9, 13, 19];
    const subs = ['Ideal para começar', 'Tamanho intermediário', 'Tabuleiro oficial'];
    final cores = [AppColors.ok, AppColors.accent, AppColors.danger];
    return PerguntaAnimada(
      icone: Icons.crop_square,
      titulo: 'Qual tabuleiro?',
      filhos: [
        for (var i = 0; i < tamanhos.length; i++)
          OpcaoNivel(
            icone: Icons.grid_4x4,
            titulo: '${tamanhos[i]}×${tamanhos[i]}',
            subtitulo: subs[i],
            cor: cores[i],
            pulsando: escolhido == i,
            esmaecida: escolhido != null && escolhido != i,
            onTap: () => escolher(i, () {
              _tamanho = tamanhos[i];
              // dois jogadores: não há cor a escolher, a partida começa já
              if (_contraRival) {
                irPara(4);
              } else {
                _abrirJogo();
              }
            }),
          ),
      ],
    );
  }

  Widget _perguntaCor() {
    return PerguntaAnimada(
      icone: Icons.contrast,
      titulo: 'Com qual cor você joga?',
      filhos: [
        OpcaoGrande(
          icone: Icons.circle,
          titulo: 'Pretas',
          subtitulo: 'Jogam primeiro',
          cor: AppColors.accent,
          pulsando: escolhido == 0,
          esmaecida: escolhido != null && escolhido != 0,
          onTap: () => escolher(0, () => _comecar(CorGo.preto)),
        ),
        OpcaoGrande(
          icone: Icons.circle_outlined,
          titulo: 'Brancas',
          subtitulo: 'Jogam depois (ganham 6,5 de compensação)',
          cor: AppColors.accent,
          pulsando: escolhido == 1,
          esmaecida: escolhido != null && escolhido != 1,
          onTap: () => escolher(1, () => _comecar(CorGo.branco)),
        ),
      ],
    );
  }

  void _comecar(CorGo cor) {
    _cor = cor;
    _abrirJogo();
  }
}
