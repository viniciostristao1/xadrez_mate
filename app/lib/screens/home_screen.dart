import 'package:flutter/material.dart';

import '../services/i18n.dart';
import '../theme/app_colors.dart';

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

class _HomeScreenState extends State<HomeScreen> {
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
              if (_go) ..._cartoesGo() else ..._cartoesXadrez(),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _cartoesXadrez() => [
        _BigButton(
          icon: Icons.sports_esports_outlined,
          title: S.jogar,
          subtitle: S.jogarSub,
          onTap: widget.onJogar,
        ),
        const SizedBox(height: 8),
        _BigButton(
          icon: Icons.flag_outlined,
          title: S.mates,
          subtitle: S.matesSub,
          onTap: widget.onMates,
        ),
        const SizedBox(height: 8),
        _BigButton(
          icon: Icons.bolt_outlined,
          title: S.tatica,
          subtitle: S.taticaSub,
          onTap: widget.onTatica,
        ),
        const SizedBox(height: 8),
        _BigButton(
          icon: Icons.shield_outlined,
          title: S.defesa,
          subtitle: S.defesaSub,
          onTap: widget.onDefesa,
        ),
        const SizedBox(height: 8),
        _BigButton(
          icon: Icons.menu_book_outlined,
          title: 'Aberturas',
          subtitle: 'Do zero à transição — Italiana como PoC',
          onTap: widget.onAberturas,
        ),
      ];

  List<Widget> _cartoesGo() => [
        _BigButton(
          icon: Icons.school_outlined,
          title: 'Aprender o Go',
          subtitle: 'Tutorial animado, com balões de dica',
          onTap: widget.onGoAprender,
        ),
        const SizedBox(height: 8),
        _BigButton(
          icon: Icons.sports_esports_outlined,
          title: 'Jogar livre',
          subtitle: 'Contra o rival ou com alguém do lado',
          onTap: widget.onGoJogar,
        ),
      ];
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

class _BigButton extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  const _BigButton({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
          child: Row(
            children: [
              Container(
                width: 46,
                height: 46,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.surfaceAlt,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.border),
                ),
                child: Icon(icon, color: AppColors.accent, size: 24),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        color: AppColors.text,
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 1),
                    Text(
                      subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          color: AppColors.dim, fontSize: 12, height: 1.25),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right, color: AppColors.faint, size: 26),
            ],
          ),
        ),
      ),
    );
  }
}
