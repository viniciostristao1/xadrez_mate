import 'package:flutter/material.dart';

import '../services/i18n.dart';
import '../theme/app_colors.dart';
import '../widgets/perguntas_animadas.dart';

/// Página principal: escolher entre JOGAR, MATES e TÁTICA + configurações
/// (engrenagem: idioma e layout das peças).
///
/// No topo há quatro logos clicáveis, lado a lado: Xadrez, Go, Equation HL e
/// Trilha.
/// Tocar num escolhe o modo e troca os cartões abaixo.
class HomeScreen extends StatefulWidget {
  final VoidCallback onJogar;
  final VoidCallback onMates;
  final VoidCallback onTatica;
  final VoidCallback onDefesa;
  final VoidCallback onAberturas;
  final VoidCallback onGoAprender;
  final VoidCallback onGoJogar;
  final VoidCallback onEqAprender;
  final VoidCallback onEqJogar;
  final VoidCallback onEqMao;
  final VoidCallback onEqRegras;
  final VoidCallback onTrJogar;
  final VoidCallback onTrTutorial;
  final VoidCallback onTrAprender;
  final VoidCallback onTrRegras;
  final VoidCallback onConfig;

  /// Logo que já vem escolhido (o último jogo usado) e o aviso de troca.
  final int jogoInicial;
  final ValueChanged<int>? onTrocarJogo;

  const HomeScreen({
    super.key,
    this.jogoInicial = 0,
    this.onTrocarJogo,
    required this.onJogar,
    required this.onMates,
    required this.onTatica,
    required this.onDefesa,
    VoidCallback? onAberturas,
    VoidCallback? onGoAprender,
    VoidCallback? onGoJogar,
    VoidCallback? onEqAprender,
    VoidCallback? onEqJogar,
    VoidCallback? onEqMao,
    VoidCallback? onEqRegras,
    VoidCallback? onTrJogar,
    VoidCallback? onTrTutorial,
    VoidCallback? onTrAprender,
    VoidCallback? onTrRegras,
    required this.onConfig,
  })  : onAberturas = onAberturas ?? _noop,
        onGoAprender = onGoAprender ?? _noop,
        onGoJogar = onGoJogar ?? _noop,
        onEqAprender = onEqAprender ?? _noop,
        onEqJogar = onEqJogar ?? _noop,
        onEqMao = onEqMao ?? _noop,
        onEqRegras = onEqRegras ?? _noop,
        onTrJogar = onTrJogar ?? _noop,
        onTrTutorial = onTrTutorial ?? _noop,
        onTrAprender = onTrAprender ?? _noop,
        onTrRegras = onTrRegras ?? _noop;

  static void _noop() {}

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin, PerguntasComPulso<HomeScreen> {
  /// Qual logo está escolhido, na ordem de [_logos].
  late int _modo = widget.jogoInicial.clamp(0, _logos.length - 1);

  static const _logos = [
    ('Xadrez', 'assets/icon/app_icon.png'),
    ('Go', 'assets/icon/go_logo.png'),
    ('Equation HL', 'assets/icon/equacao_logo.png'),
    ('Trilha', 'assets/icon/trilha_logo.png'),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Mateflow',
          style: TextStyle(
              fontWeight: AppColors.pesoTitulo, letterSpacing: 0.4),
        ),
        actions: [
          // engrenagem pequena no canto superior direito
          IconButton(
            icon: const Icon(Icons.settings_outlined, size: 28),
            tooltip: S.configuracoes,
            onPressed: widget.onConfig,
            visualDensity: VisualDensity.compact,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
          ),
        ],
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // cada logo tem a sua coluna: em 360 px, os quatro cabem justos
              Center(
                child: ConstrainedBox(
                  constraints: BoxConstraints(maxWidth: 96.0 * _logos.length),
                  child: Row(
                    children: [
                      for (final (i, (legenda, asset)) in _logos.indexed)
                        Expanded(
                          child: _ModoLogo(
                            asset: asset,
                            legenda: legenda,
                            selecionado: _modo == i,
                            onTap: () {
                              setState(() => _modo = i);
                              widget.onTrocarJogo?.call(i);
                            },
                          ),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 10),
              // a chave muda com o modo: trocar de logo refaz a entrada animada
              KeyedSubtree(
                key: ValueKey(_modo),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: switch (_modo) {
                    1 => _cartoesGo(),
                    2 => _cartoesEquacao(),
                    3 => _cartoesTrilha(),
                    _ => _cartoesXadrez(),
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _cartoesXadrez() => _cartoes([
        _Cartao(
          icone: Icons.sports_esports_outlined,
          titulo: S.jogar,
          subtitulo: S.jogarSub,
          onTap: widget.onJogar,
        ),
        _Cartao(
          icone: Icons.flag_outlined,
          titulo: S.mates,
          subtitulo: S.matesSub,
          onTap: widget.onMates,
        ),
        _Cartao(
          icone: Icons.bolt_outlined,
          titulo: S.tatica,
          subtitulo: S.taticaSub,
          onTap: widget.onTatica,
        ),
        _Cartao(
          icone: Icons.shield_outlined,
          titulo: S.defesa,
          subtitulo: S.defesaSub,
          onTap: widget.onDefesa,
        ),
        _Cartao(
          icone: Icons.menu_book_outlined,
          titulo: 'Aberturas',
          subtitulo: 'Do primeiro lance ao plano, passo a passo',
          onTap: widget.onAberturas,
        ),
      ]);

  List<Widget> _cartoesGo() => _cartoes([
        _Cartao(
          icone: Icons.sports_esports_outlined,
          titulo: 'Jogar',
          subtitulo: 'Contra o rival ou com alguém do lado',
          onTap: widget.onGoJogar,
        ),
        _Cartao(
          icone: Icons.school_outlined,
          titulo: 'Aprender o Go',
          subtitulo: 'Tutorial animado, com balões de dica',
          onTap: widget.onGoAprender,
        ),
      ]);

  List<Widget> _cartoesEquacao() => _cartoes([
        _Cartao(
          icone: Icons.sports_esports_outlined,
          titulo: 'Jogar',
          subtitulo: 'Contra o rival, valendo fichas',
          onTap: widget.onEqJogar,
        ),
        _Cartao(
          icone: Icons.play_lesson_outlined,
          titulo: 'Tutorial',
          subtitulo: 'Passo a passo, do começo ao fim',
          onTap: widget.onEqMao,
        ),
        _Cartao(
          icone: Icons.school_outlined,
          titulo: 'Aprender o Equation HL',
          subtitulo: 'Lições curtas, com exercícios',
          onTap: widget.onEqAprender,
        ),
        _Cartao(
          icone: Icons.menu_book_outlined,
          titulo: 'Regras',
          subtitulo: 'O regulamento completo',
          onTap: widget.onEqRegras,
        ),
      ]);

  List<Widget> _cartoesTrilha() => _cartoes([
        _Cartao(
          icone: Icons.sports_esports_outlined,
          titulo: 'Jogar',
          subtitulo: 'Contra o rival ou com alguém do lado',
          onTap: widget.onTrJogar,
        ),
        _Cartao(
          icone: Icons.play_lesson_outlined,
          titulo: 'Tutorial',
          subtitulo: 'Passo a passo, jogando no tabuleiro',
          onTap: widget.onTrTutorial,
        ),
        _Cartao(
          icone: Icons.school_outlined,
          titulo: 'Aprender a Trilha',
          subtitulo: 'Lições curtas, com exercícios',
          onTap: widget.onTrAprender,
        ),
        _Cartao(
          icone: Icons.menu_book_outlined,
          titulo: 'Regras',
          subtitulo: 'As da final de O Jogo do Diabo',
          onTap: widget.onTrRegras,
        ),
      ]);

  /// Cartões no mesmo formato do "Aprender o Go" (OpcaoGrande): entram um a um
  /// e, ao toque, pulsam antes de abrir a tela escolhida. Ao voltar, o pulso é
  /// desfeito para o cartão poder ser tocado de novo.
  List<Widget> _cartoes(List<_Cartao> itens) => [
        for (var i = 0; i < itens.length; i++) ...[
          if (i > 0) const SizedBox(height: 12),
          ApareceEscalonado(
            ordem: i,
            child: OpcaoGrande(
              icone: itens[i].icone,
              titulo: itens[i].titulo,
              subtitulo: itens[i].subtitulo,
              cor: AppColors.accent,
              pulsando: escolhido == i,
              esmaecida: escolhido != null && escolhido != i,
              onTap: () => escolher(i, () {
                itens[i].onTap();
                if (mounted) setState(() => escolhido = null);
              }),
            ),
          ),
        ],
      ];
}

/// Dados de um cartão da home (ícone, título, legenda e ação).
class _Cartao {
  final IconData icone;
  final String titulo;
  final String subtitulo;
  final VoidCallback onTap;

  const _Cartao({
    required this.icone,
    required this.titulo,
    required this.subtitulo,
    required this.onTap,
  });
}

/// Logo clicável que escolhe o modo. O selecionado fica com a borda em destaque
/// e opacidade total; o outro fica esmaecido.
class _ModoLogo extends StatelessWidget {
  final String asset;
  final String legenda;
  final bool selecionado;
  final VoidCallback onTap;

  const _ModoLogo({
    required this.asset,
    required this.legenda,
    required this.selecionado,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selecionado,
      label: legenda,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedOpacity(
              duration: const Duration(milliseconds: 200),
              opacity: selecionado ? 1 : 0.45,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: 60,
                height: 60,
                decoration: BoxDecoration(
                  color: Colors.black,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: selecionado ? AppColors.accent : AppColors.border,
                    width: 2,
                  ),
                  boxShadow: selecionado
                      ? const [
                          BoxShadow(
                            color: Colors.black54,
                            blurRadius: 12,
                            offset: Offset(0, 3),
                          ),
                        ]
                      : const [],
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: Image.asset(asset, fit: BoxFit.cover),
                ),
              ),
            ),
            const SizedBox(height: 4),
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                legenda,
                style: TextStyle(
                  color: selecionado ? AppColors.text : AppColors.dim,
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

