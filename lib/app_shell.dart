import 'package:material_ui/material_ui.dart';

import 'app_theme.dart';
import 'screens/exercises_screen.dart';
import 'screens/home_screen.dart';
import 'screens/learn_screen.dart';
import 'screens/logic_screen.dart';
import 'screens/projection_screen.dart';
import 'screens/reasoning_screen.dart';
import 'screens/representation_screen.dart';
import 'screens/transformations_screen.dart';

class _Destination {
  const _Destination(this.label, this.icon);
  final String label;
  final IconData icon;
}

const _destinations = [
  _Destination('Accueil', Icons.home_outlined),
  _Destination('Apprendre', Icons.menu_book_outlined),
  _Destination('Représentation', Icons.account_tree_outlined),
  _Destination('Projection', Icons.join_inner_outlined),
  _Destination('Généralisation et spécialisation', Icons.alt_route),
  _Destination('Traduction logique', Icons.functions),
  _Destination('Raisonnement', Icons.psychology_outlined),
  _Destination('Exercices', Icons.fact_check_outlined),
];

class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  var selected = 0;

  void _navigate(int index) {
    setState(() => selected = index);
    if (Scaffold.maybeOf(context)?.isDrawerOpen ?? false) {
      Navigator.pop(context);
    }
  }

  Widget _screen() => switch (selected) {
    0 => HomeScreen(onNavigate: _navigate),
    1 => const LearnScreen(),
    2 => const RepresentationScreen(),
    3 => const ProjectionScreen(),
    4 => const TransformationsScreen(),
    5 => const LogicScreen(),
    6 => const ReasoningScreen(),
    _ => const ExercisesScreen(),
  };

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final desktop = constraints.maxWidth >= 980;
      final navigation = _SideNavigation(
        selected: selected,
        onSelected: _navigate,
      );
      return Scaffold(
        drawer: desktop ? null : Drawer(width: 270, child: navigation),
        body: Row(
          children: [
            if (desktop) SizedBox(width: 250, child: navigation),
            Expanded(
              child: Column(
                children: [
                  _TopBar(
                    label: _destinations[selected].label,
                    showMenu: !desktop,
                  ),
                  Expanded(
                    child: SingleChildScrollView(
                      key: PageStorageKey(selected),
                      padding: EdgeInsets.symmetric(
                        horizontal: desktop ? 38 : 18,
                        vertical: desktop ? 34 : 24,
                      ),
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 1440),
                          child: AnimatedSwitcher(
                            duration: const Duration(milliseconds: 220),
                            child: KeyedSubtree(
                              key: ValueKey(selected),
                              child: _screen(),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    },
  );
}

class _TopBar extends StatelessWidget {
  const _TopBar({required this.label, required this.showMenu});
  final String label;
  final bool showMenu;

  @override
  Widget build(BuildContext context) => Container(
    height: 72,
    padding: const EdgeInsets.symmetric(horizontal: 24),
    decoration: const BoxDecoration(
      color: Colors.white,
      border: Border(bottom: BorderSide(color: AirColors.border)),
    ),
    child: Row(
      children: [
        if (showMenu)
          Builder(
            builder: (context) => IconButton(
              tooltip: 'Ouvrir le menu',
              onPressed: () => Scaffold.of(context).openDrawer(),
              icon: const Icon(Icons.menu),
            ),
          ),
        if (showMenu) const SizedBox(width: 5),
        const Text(
          'Espace pédagogique',
          style: TextStyle(color: AirColors.muted, fontSize: 11),
        ),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 12),
          child: Text('/', style: TextStyle(color: AirColors.border)),
        ),
        Flexible(
          child: Text(
            label,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: AirColors.graphite,
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        const Spacer(),
        if (!showMenu)
          const Row(
            children: [
              Icon(Icons.flight_takeoff, size: 16, color: AirColors.muted),
              SizedBox(width: 7),
              Text(
                'Le transport aérien, autrement',
                style: TextStyle(color: AirColors.muted, fontSize: 10),
              ),
              SizedBox(width: 18),
            ],
          ),
        const CircleAvatar(
          radius: 17,
          backgroundColor: AirColors.sky,
          child: Text(
            'AG',
            style: TextStyle(
              color: Color(0xFF58749A),
              fontWeight: FontWeight.w700,
              fontSize: 10,
            ),
          ),
        ),
      ],
    ),
  );
}

class _SideNavigation extends StatelessWidget {
  const _SideNavigation({required this.selected, required this.onSelected});
  final int selected;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) => Material(
    color: AirColors.navy,
    child: SafeArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(24, 22, 20, 32),
            child: Row(
              children: [
                _AirGraphMark(),
                SizedBox(width: 10),
                Text(
                  'AirGraph.',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 26,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -1,
                  ),
                ),
              ],
            ),
          ),
          const Padding(
            padding: EdgeInsets.fromLTRB(24, 0, 18, 13),
            child: Text(
              'VOTRE ESPACE D’EXPLORATION',
              style: TextStyle(
                color: Color(0xFF8498B2),
                fontSize: 8,
                fontWeight: FontWeight.w700,
                letterSpacing: 1.5,
              ),
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              children: [
                for (var i = 0; i < _destinations.length; i++)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: ListTile(
                      dense: true,
                      minTileHeight: 44,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                      ),
                      tileColor: selected == i
                          ? AirColors.blue
                          : Colors.transparent,
                      leading: Icon(
                        _destinations[i].icon,
                        color: selected == i
                            ? Colors.white
                            : const Color(0xFFAFC0D5),
                        size: 19,
                      ),
                      title: Text(
                        _destinations[i].label,
                        style: TextStyle(
                          color: selected == i
                              ? Colors.white
                              : const Color(0xFFB5C4D9),
                          fontSize: 11,
                          fontWeight: selected == i
                              ? FontWeight.w600
                              : FontWeight.w400,
                        ),
                      ),
                      trailing: selected == i
                          ? const Icon(
                              Icons.circle,
                              size: 5,
                              color: Colors.white,
                            )
                          : null,
                      onTap: () {
                        onSelected(i);
                        if (Navigator.canPop(context)) {
                          Navigator.pop(context);
                        }
                      },
                    ),
                  ),
              ],
            ),
          ),
          Container(
            margin: const EdgeInsets.all(18),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFF1B3454),
              border: Border.all(color: const Color(0xFF304666)),
              borderRadius: BorderRadius.circular(10),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.auto_awesome, color: Color(0xFF74D0E5)),
                SizedBox(height: 10),
                Text(
                  'Un moteur réel, des étapes visibles.',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                SizedBox(height: 7),
                Text(
                  'Sans compte, sans backend, avec stockage local.',
                  style: TextStyle(
                    color: Color(0xFFA1B2CB),
                    fontSize: 9,
                    height: 1.6,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

class _AirGraphMark extends StatelessWidget {
  const _AirGraphMark();

  @override
  Widget build(BuildContext context) => SizedBox(
    width: 36,
    height: 36,
    child: Stack(
      children: const [
        Positioned(
          left: 8,
          top: 3,
          child: Icon(Icons.flight_takeoff, color: Color(0xFF76D8EA), size: 28),
        ),
        Positioned(
          left: 2,
          bottom: 4,
          child: Icon(Icons.circle, size: 5, color: Color(0xFF76D8EA)),
        ),
        Positioned(
          right: 0,
          bottom: 9,
          child: Icon(Icons.circle, size: 5, color: Color(0xFF76D8EA)),
        ),
      ],
    ),
  );
}
