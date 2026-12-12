import 'package:flutter/material.dart';
import '../widgets/rota_suave.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../services/go_partida_service.dart';
import '../widgets/botao_ajuste.dart';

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
///   2b. (jogar) Início: Retomar partida (se houver) | Nova partida (com o
///       último nível, tabuleiro e cor, que os botões abaixo mostram e trocam)
///       | Dois jogadores → tabuleiro.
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
  Map<String, dynamic>? _salva;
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

  @override
  void initState() {
    super.initState();
    if (widget.aprender != null) {
      _aprender = widget.aprender;
      passo = 1;
    }
    _carregar();
    _carregarJogo();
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

  Future<void> _carregarJogo() async {
    final esc = await GoPartidaService.escolhas();
    final salva = await GoPartidaService.carregar();
    if (!mounted) return;
    setState(() {
      _nivel = esc.nivel;
      _tamanho = esc.tamanho;
      _cor = esc.cor == 'branco' ? CorGo.branco : CorGo.preto;
      _salva = salva;
    });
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

  /// Abre a partida e, ao voltar, mostra o início com a partida em andamento.
  Future<void> _abrirJogo({Map<String, dynamic>? retomar}) async {
    await Navigator.of(context).push(rotaSuave(
      builder: (_) => retomar == null
          ? GoJogoScreen(
              tamanho: _tamanho,
              contraRival: _contraRival,
              corHumana: _cor,
              nivelRival: _nivel,
            )
          : GoJogoScreen(
              tamanho: ((retomar['tamanho'] as num?)?.toInt() ?? 9),
              contraRival: retomar['rival'] == true,
              corHumana:
                  retomar['cor'] == 'branco' ? CorGo.branco : CorGo.preto,
              nivelRival: ((retomar['nivel'] as num?)?.toInt() ?? 1).clamp(1, 3),
              retomar: retomar,
            ),
    ));
    if (!mounted) return;
    await _carregarJogo();
    irPara(1);
  }

  Future<void> _retomar() async {
    final salva = _salva;
    if (salva != null) await _abrirJogo(retomar: salva);
  }

  Future<void> _novaPartida() async {
    if (_salva != null) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: AppColors.surface,
          title: Text('Descartar a partida em andamento?',
              style: TextStyle(color: AppColors.text, fontSize: 18)),
          content: Text('Começar uma nova partida apaga a que está salva.',
              style: TextStyle(color: AppColors.dim)),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: const Text('Cancelar')),
            FilledButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: const Text('Nova partida')),
          ],
        ),
      );
      if (ok != true) return;
    }
    escolher(_salva != null ? 1 : 0, _iniciarRival);
  }

  Future<void> _iniciarRival() async {
    _contraRival = true;
    await GoPartidaService.apagar();
    await _abrirJogo();
  }

  Future<T?> _lista<T>(String titulo, List<Widget> Function(BuildContext) itens) {
    return showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(titulo,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      color: AppColors.text,
                      fontSize: 18,
                      fontWeight: FontWeight.w800)),
              const SizedBox(height: 12),
              ...itens(ctx),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _escolherNivel() async {
    const subs = [
      'Às vezes captura, sem plano',
      'Pensa no placar, um lance à frente',
      'Sempre o lance que mais ganha pontos',
    ];
    final cores = [AppColors.ok, AppColors.accent, AppColors.danger];
    final n = await _lista<int>('Qual nível do rival?', (ctx) => [
          for (var i = 0; i < _niveisRival.length; i++) ...[
            OpcaoNivel(
              icone: Icons.smart_toy_outlined,
              titulo: _niveisRival[i],
              subtitulo: subs[i],
              cor: cores[i],
              pulsando: _nivel == i + 1,
              esmaecida: false,
              onTap: () => Navigator.pop(ctx, i + 1),
            ),
            const SizedBox(height: 8),
          ],
        ]);
    if (n == null || !mounted) return;
    setState(() => _nivel = n);
    GoPartidaService.salvarEscolhas(nivel: n);
  }

  Future<void> _escolherTamanho() async {
    const tamanhos = [9, 13, 19];
    const subs = ['Ideal para começar', 'Tamanho intermediário', 'Tabuleiro oficial'];
    final cores = [AppColors.ok, AppColors.accent, AppColors.danger];
    final t = await _lista<int>('Qual tabuleiro?', (ctx) => [
          for (var i = 0; i < tamanhos.length; i++) ...[
            OpcaoNivel(
              icone: Icons.grid_4x4,
              titulo: '${tamanhos[i]}×${tamanhos[i]}',
              subtitulo: subs[i],
              cor: cores[i],
              pulsando: _tamanho == tamanhos[i],
              esmaecida: false,
              onTap: () => Navigator.pop(ctx, tamanhos[i]),
            ),
            const SizedBox(height: 8),
          ],
        ]);
    if (t == null || !mounted) return;
    setState(() => _tamanho = t);
    GoPartidaService.salvarEscolhas(tamanho: t);
  }

  Future<void> _escolherCor() async {
    final c = await _lista<CorGo>('Com qual cor você joga?', (ctx) => [
          OpcaoGrande(
            icone: Icons.circle,
            titulo: 'Pretas',
            subtitulo: 'Jogam primeiro',
            cor: AppColors.accent,
            pulsando: _cor == CorGo.preto,
            esmaecida: false,
            onTap: () => Navigator.pop(ctx, CorGo.preto),
          ),
          const SizedBox(height: 8),
          OpcaoGrande(
            icone: Icons.circle_outlined,
            titulo: 'Brancas',
            subtitulo: 'Jogam depois (ganham 6,5 de compensação)',
            cor: AppColors.accent,
            pulsando: _cor == CorGo.branco,
            esmaecida: false,
            onTap: () => Navigator.pop(ctx, CorGo.branco),
          ),
        ]);
    if (c == null || !mounted) return;
    setState(() => _cor = c);
    GoPartidaService.salvarEscolhas(cor: c.name);
  }

  String _resumoSalva(Map<String, dynamic> m) {
    final n = (m['lances'] as List?)?.length ?? 0;
    final t = (m['tamanho'] as num?)?.toInt() ?? 9;
    final quem = m['rival'] == true
        ? '${_niveisRival[(((m['nivel'] as num?)?.toInt() ?? 1) - 1).clamp(0, 2)]}'
            ' · ${m['cor'] == 'branco' ? 'Brancas' : 'Pretas'}'
        : 'Dois jogadores';
    return '$quem · $t×$t · $n ${n == 1 ? 'lance' : 'lances'}';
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
                if (_aprender != false || passo >= 2) ...[
                  ProgressoPerguntas(
                    passo: _aprender == false ? passo - 2 : passo,
                    total: _aprender == false ? 1 : (_aprender == null ? 1 : 2),
                  ),
                  const SizedBox(height: 10),
                  FichasResumo(fichas: _fichas()),
                ],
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
        if (passo >= 1 && _aprender == true) 'Aprender o Go',
        if (passo >= 2 && _aprender == false) 'Dois jogadores',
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
    return passo == 1 ? _inicioJogar() : _perguntaTamanho2p();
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

  Widget _inicioJogar() {
    final b = _salva != null ? 1 : 0; // deslocamento dos índices de pulso
    final nivelCor = [AppColors.ok, AppColors.accent, AppColors.danger][_nivel - 1];
    return PerguntaAnimada(
      icone: Icons.sports_esports_outlined,
      titulo: 'O que vamos jogar?',
      filhos: [
        if (_salva != null)
          OpcaoGrande(
            icone: Icons.play_circle_outline,
            titulo: 'Retomar partida',
            subtitulo: _resumoSalva(_salva!),
            cor: AppColors.ok,
            pulsando: escolhido == 0,
            esmaecida: escolhido != null && escolhido != 0,
            onTap: () => escolher(0, _retomar),
          ),
        OpcaoGrande(
          icone: Icons.smart_toy_outlined,
          titulo: 'Nova partida',
          subtitulo: 'Contra o rival · ${_niveisRival[_nivel - 1]} · '
              '$_tamanho×$_tamanho · ${_cor == CorGo.preto ? 'Pretas' : 'Brancas'}',
          cor: AppColors.accent,
          pulsando: escolhido == b,
          esmaecida: escolhido != null && escolhido != b,
          onTap: _novaPartida,
        ),
        Row(
          children: [
            Expanded(
              child: BotaoAjuste(
                rotulo: 'Nível',
                valor: _niveisRival[_nivel - 1],
                cor: nivelCor,
                onTap: _escolherNivel,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: BotaoAjuste(
                rotulo: 'Jogar de',
                valor: _cor == CorGo.preto ? 'Pretas' : 'Brancas',
                cor: AppColors.accent,
                onTap: _escolherCor,
              ),
            ),
          ],
        ),
        BotaoAjuste(
          rotulo: 'Tabuleiro',
          valor: '$_tamanho×$_tamanho',
          cor: AppColors.accent,
          onTap: _escolherTamanho,
        ),
        OpcaoGrande(
          icone: Icons.group_outlined,
          titulo: 'Dois jogadores',
          subtitulo: 'Revezando no mesmo aparelho',
          cor: AppColors.accent,
          pulsando: escolhido == b + 1,
          esmaecida: escolhido != null && escolhido != b + 1,
          onTap: () => escolher(b + 1, () => irPara(2)),
        ),
      ],
    );
  }

  /// Dois jogadores: só falta o tabuleiro; escolher já começa a partida.
  Widget _perguntaTamanho2p() {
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
            onTap: () => escolher(i, () async {
              _tamanho = tamanhos[i];
              _contraRival = false;
              GoPartidaService.salvarEscolhas(tamanho: _tamanho);
              await GoPartidaService.apagar();
              await _abrirJogo();
            }),
          ),
      ],
    );
  }
}
