import 'package:flutter/material.dart';

import '../services/i18n.dart';
import '../theme/app_colors.dart';
import '../widgets/perguntas_animadas.dart';

/// Página principal: escolher entre JOGAR, MATES e TÁTICA + configurações
/// (engrenagem: idioma e layout das peças).
///
/// No topo há dois logos clicáveis, lado a lado: o do Mateflow (xadrez) e o do
/// Go. Tocar num escolhe o modo: Xadrez mostra os cartões de xadrez; Go mostra
/// os dois atalhos do jogo chinês (aprender ou jogar livre).
class HomeScreen extends StatefulWidget {
  final VoidCallback onJogar;
  final VoidCallback onMates;
  final VoidCallback onTatica;
  final VoidCallback onDefesa;
  final VoidCallback onAberturas;
  final VoidCallback onGoAprender;
  final VoidCallback onGoJogar;
  final VoidCallback onConfig;

  const HomeScreen({
    super.key,
    required this.onJogar,
    required this.onMates,
    required this.onTatica,
    required this.onDefesa,
    VoidCallback? onAberturas,
    VoidCallback? onGoAprender,
    VoidCallback? onGoJogar,
    required this.onConfig,
  })  : onAberturas = onAberturas ?? _noop,
        onGoAprender = onGoAprender ?? _noop,
        onGoJogar = onGoJogar ?? _noop;

  static void _noop() {}

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen>
    with SingleTickerProviderStateMixin, PerguntasComPulso<HomeScreen> {
  /// false = cartões de xadrez; true = cartões do Go.
  bool _go = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Mateflow',
          style: TextStyle(fontWeight: FontWeight.w900, letterSpacing: 0.4),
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
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _ModoLogo(
                    asset: 'assets/icon/app_icon.png',
                    legenda: 'Xadrez',
                    selecionado: !_go,
                    onTap: () => setState(() => _go = false),
                  ),
                  const SizedBox(width: 28),
                  _ModoLogo(
                    asset: 'assets/icon/go_logo.jpg',
                    legenda: 'Go',
                    selecionado: _go,
                    onTap: () => setState(() => _go = true),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              // a chave muda com o modo: trocar de logo refaz a entrada animada
              KeyedSubtree(
                key: ValueKey(_go),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: _go ? _cartoesGo() : _cartoesXadrez(),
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
          subtitulo: 'Do zero à transição — Italiana como PoC',
          onTap: widget.onAberturas,
        ),
      ]);

  List<Widget> _cartoesGo() => _cartoes([
        _Cartao(
          icone: Icons.sports_esports_outlined,
          titulo: 'Jogar livre',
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
            Text(
              legenda,
              style: TextStyle(
                color: selecionado ? AppColors.text : AppColors.dim,
                fontSize: 12,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

