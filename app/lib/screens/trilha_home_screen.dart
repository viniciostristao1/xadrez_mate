import 'package:flutter/material.dart';

import '../data/trilha_passos.dart';
import '../engine/trilha.dart';
import '../services/trilha_partida_service.dart';
import '../theme/app_colors.dart';
import '../widgets/botao_ajuste.dart';
import '../widgets/perguntas_animadas.dart';
import '../widgets/rota_suave.dart';
import 'trilha_guia_screen.dart';
import 'trilha_jogo_screen.dart';

/// O Tutorial da Trilha. No fim, leva à tela de jogar; [daTelaDeJogar] só volta,
/// porque ela já está embaixo.
Route<void> rotaTutorialTrilha({bool daTelaDeJogar = false}) => rotaSuave(
  builder: (context) => TrilhaGuiaScreen(
    titulo: 'Tutorial',
    passos: tutorialTrilha,
    etapas: etapasTutorialTrilha,
    onConcluida: TrilhaPartidaService.marcarConhece,
    rotuloFim: 'Jogar agora',
    onFim: daTelaDeJogar
        ? null
        : () => Navigator.of(context).pushReplacement(
            rotaSuave(builder: (_) => const TrilhaJogarScreen()),
          ),
  ),
);

/// Entrada do Jogar: retomar, nova partida (com os últimos ajustes, que os
/// botões mostram e trocam) ou dois jogadores.
class TrilhaJogarScreen extends StatefulWidget {
  const TrilhaJogarScreen({super.key});

  @override
  State<TrilhaJogarScreen> createState() => _TrilhaJogarScreenState();
}

class _TrilhaJogarScreenState extends State<TrilhaJogarScreen>
    with SingleTickerProviderStateMixin, PerguntasComPulso<TrilhaJogarScreen> {
  AjustesTrilha _a = const AjustesTrilha();
  TrilhaSalva? _salva;
  bool _conhece = true;

  @override
  void initState() {
    super.initState();
    _carregar();
  }

  Future<void> _carregar() async {
    final a = await TrilhaPartidaService.ajustes();
    final salva = await TrilhaPartidaService.carregar();
    final conhece = await TrilhaPartidaService.conhece();
    if (!mounted) return;
    setState(() {
      _a = a;
      _salva = salva;
      _conhece = conhece;
      escolhido = null;
    });
  }

  void _mudar(AjustesTrilha a) {
    setState(() => _a = a);
    TrilhaPartidaService.salvarAjustes(a);
  }

  Future<void> _abrir({required bool contraRival}) async {
    await TrilhaPartidaService.apagar();
    if (!mounted) return;
    await Navigator.of(context).push(
      rotaSuave<void>(
        builder: (_) =>
            TrilhaJogoScreen(ajustes: _a.com(contraRival: contraRival)),
      ),
    );
    await _carregar();
  }

  Future<void> _retomar() async {
    final s = _salva!;
    await Navigator.of(context).push(
      rotaSuave<void>(
        builder: (_) =>
            TrilhaJogoScreen(ajustes: s.ajustes, retomar: s.partida),
      ),
    );
    await _carregar();
  }

  Future<void> _nova(int indice, {required bool contraRival}) async {
    if (_salva != null) {
      final ok = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          backgroundColor: AppColors.surface,
          title: Text(
            'Descartar a partida em andamento?',
            style: TextStyle(color: AppColors.text, fontSize: 18),
          ),
          content: Text(
            'Começar uma nova partida apaga a que está salva.',
            style: TextStyle(color: AppColors.dim),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Cancelar'),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Nova partida'),
            ),
          ],
        ),
      );
      if (ok != true) return;
    }
    escolher(indice, () => _abrir(contraRival: contraRival));
  }

  /// Lista de opções que sobe de baixo; [itens] = (ícone, título, legenda, cor,
  /// valor).
  Future<void> _escolherEm<T>(
    String titulo,
    T atual,
    List<(IconData, String, String, Color, T)> itens,
    AjustesTrilha Function(T) aplicar,
  ) async {
    final v = await showModalBottomSheet<T>(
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
              Text(
                titulo,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppColors.text,
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 12),
              for (final (icone, nome, legenda, cor, valor) in itens) ...[
                OpcaoNivel(
                  icone: icone,
                  titulo: nome,
                  subtitulo: legenda,
                  cor: cor,
                  pulsando: valor == atual,
                  esmaecida: false,
                  onTap: () => Navigator.pop(ctx, valor),
                ),
                const SizedBox(height: 8),
              ],
            ],
          ),
        ),
      ),
    );
    if (v != null && mounted) _mudar(aplicar(v));
  }

  List<Color> get _coresNivel => [
    AppColors.ok,
    AppColors.accent,
    AppColors.danger,
  ];

  void _escolherNivel() => _escolherEm('Qual nível do rival?', _a.nivel, [
    for (final (i, legenda) in const [
      'Erra bastante: bom para começar',
      'Fecha, tapa e pensa um pouco à frente',
      'Planeja longe e quase não erra',
    ].indexed)
      (
        Icons.smart_toy_outlined,
        niveisTrilha[i],
        legenda,
        _coresNivel[i],
        i + 1,
      ),
  ], (v) => _a.com(nivel: v));

  void _escolherCor() => _escolherEm('Com qual cor você joga?', _a.cor, [
    (
      Icons.circle,
      'Pretas',
      'Começam a primeira rodada',
      AppColors.accent,
      CorTrilha.preto,
    ),
    (
      Icons.circle_outlined,
      'Brancas',
      'Jogam depois',
      AppColors.accent,
      CorTrilha.branco,
    ),
  ], (v) => _a.com(cor: v));

  void _escolherRelogio() =>
      _escolherEm('Quanto tempo por jogada?', _a.relogio, [
        (
          Icons.timer_outlined,
          '90 segundos',
          'Como na série. Se acabar, o app joga por você',
          AppColors.accent,
          true,
        ),
        (
          Icons.timer_off_outlined,
          'Sem relógio',
          'Para pensar com calma',
          AppColors.accent,
          false,
        ),
      ], (v) => _a.com(relogio: v));

  void _escolherRodadas() => _escolherEm('Quantas rodadas?', _a.meta, [
    (
      Icons.emoji_events_outlined,
      'Melhor de três',
      'Como na série: ganha quem vencer duas',
      AppColors.accent,
      2,
    ),
    (
      Icons.looks_one_outlined,
      'Uma só',
      'Partida mais curta',
      AppColors.accent,
      1,
    ),
  ], (v) => _a.com(meta: v));

  String _resumo(TrilhaSalva s) {
    final a = s.ajustes, p = s.partida;
    final quem = a.contraRival
        ? '${niveisTrilha[a.nivel - 1]} · '
              '${a.cor == CorTrilha.preto ? 'Pretas' : 'Brancas'}'
        : 'Dois jogadores';
    final eu = a.contraRival ? a.cor : CorTrilha.preto;
    final n = p.jogadas.length;
    final placar = a.meta > 1
        ? ' · Rodada ${p.rodada} · ${p.vitorias(eu)} × ${p.vitorias(eu.oposta)}'
        : '';
    return '$quem$placar · $n ${n == 1 ? 'jogada' : 'jogadas'}';
  }

  @override
  Widget build(BuildContext context) {
    final convite = !_conhece && _salva == null;
    // a ordem dos cartões na tela é o índice do "pulso" de cada um
    final b = convite || _salva != null ? 1 : 0;
    OpcaoGrande cartao(
      int i,
      IconData icone,
      String titulo,
      String legenda,
      VoidCallback onTap, {
      Color? cor,
    }) => OpcaoGrande(
      icone: icone,
      titulo: titulo,
      subtitulo: legenda,
      cor: cor ?? AppColors.accent,
      pulsando: escolhido == i,
      esmaecida: escolhido != null && escolhido != i,
      onTap: onTap,
    );
    return Scaffold(
      appBar: AppBar(title: const Text('Trilha')),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
          child: PerguntaAnimada(
            icone: Icons.sports_esports_outlined,
            titulo: 'O que vamos jogar?',
            filhos: [
              if (_salva != null)
                cartao(
                  0,
                  Icons.play_circle_outline,
                  'Retomar partida',
                  _resumo(_salva!),
                  () => escolher(0, _retomar),
                  cor: AppColors.ok,
                )
              else if (convite)
                cartao(
                  0,
                  Icons.play_lesson_outlined,
                  'Primeira vez?',
                  'Veja o Tutorial: você aprende jogando',
                  () => escolher(0, () async {
                    await Navigator.of(
                      context,
                    ).push(rotaTutorialTrilha(daTelaDeJogar: true));
                    await _carregar();
                  }),
                  cor: AppColors.ok,
                ),
              cartao(
                b,
                Icons.smart_toy_outlined,
                'Nova partida',
                'Contra o rival · ${niveisTrilha[_a.nivel - 1]} · '
                    '${_a.cor == CorTrilha.preto ? 'Pretas' : 'Brancas'}',
                () => _nova(b, contraRival: true),
              ),
              Row(
                children: [
                  Expanded(
                    child: BotaoAjuste(
                      rotulo: 'Nível',
                      valor: niveisTrilha[_a.nivel - 1],
                      cor: _coresNivel[_a.nivel - 1],
                      onTap: _escolherNivel,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: BotaoAjuste(
                      rotulo: 'Jogar de',
                      valor: _a.cor == CorTrilha.preto ? 'Pretas' : 'Brancas',
                      cor: AppColors.accent,
                      onTap: _escolherCor,
                    ),
                  ),
                ],
              ),
              Row(
                children: [
                  Expanded(
                    child: BotaoAjuste(
                      rotulo: 'Relógio',
                      valor: _a.relogio ? '90 segundos' : 'Sem',
                      cor: AppColors.accent,
                      onTap: _escolherRelogio,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: BotaoAjuste(
                      rotulo: 'Rodadas',
                      valor: _a.meta > 1 ? 'Melhor de 3' : 'Uma só',
                      cor: AppColors.accent,
                      onTap: _escolherRodadas,
                    ),
                  ),
                ],
              ),
              cartao(
                b + 1,
                Icons.group_outlined,
                'Dois jogadores',
                'Revezando no mesmo aparelho',
                () => _nova(b + 1, contraRival: false),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// A lista das lições; as feitas ganham ✓.
class TrilhaLicoesScreen extends StatefulWidget {
  const TrilhaLicoesScreen({super.key});

  @override
  State<TrilhaLicoesScreen> createState() => _TrilhaLicoesScreenState();
}

class _TrilhaLicoesScreenState extends State<TrilhaLicoesScreen>
    with SingleTickerProviderStateMixin, PerguntasComPulso<TrilhaLicoesScreen> {
  Set<String> _feitas = {};

  @override
  void initState() {
    super.initState();
    TrilhaPartidaService.licoesFeitas().then((v) {
      if (mounted) setState(() => _feitas = v);
    });
  }

  void _concluir(String id) {
    if (mounted) setState(() => _feitas = {..._feitas, id});
    TrilhaPartidaService.marcarLicao(id);
  }

  /// Uma lição leva à seguinte, sem passar pela lista; o voltar traz para cá.
  Route<void> _rota(int i) {
    final licao = licoesTrilha[i];
    final temOutra = i + 1 < licoesTrilha.length;
    return rotaSuave(
      builder: (context) => TrilhaGuiaScreen(
        titulo: licao.titulo,
        passos: licao.passos,
        onConcluida: () => _concluir(licao.id),
        rotuloFim: temOutra ? 'Próxima lição' : 'Concluir',
        onFim: temOutra
            ? () => Navigator.of(context).pushReplacement(_rota(i + 1))
            : null,
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Aprender a Trilha')),
    body: SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
        child: PerguntaAnimada(
          icone: Icons.menu_book_outlined,
          titulo: 'Qual lição?',
          filhos: [
            for (final (i, l) in licoesTrilha.indexed)
              OpcaoNivel(
                icone: l.icone,
                titulo: '${i + 1}. ${l.titulo}',
                subtitulo: _feitas.contains(l.id)
                    ? '✓ Concluída · ${l.resumo}'
                    : l.resumo,
                cor: Color.lerp(
                  AppColors.ok,
                  AppColors.accent,
                  i / (licoesTrilha.length - 1),
                )!,
                pulsando: escolhido == i,
                esmaecida: escolhido != null && escolhido != i,
                onTap: () => escolher(i, () async {
                  await Navigator.of(context).push(_rota(i));
                  if (mounted) setState(() => escolhido = null);
                }),
              ),
          ],
        ),
      ),
    ),
  );
}
