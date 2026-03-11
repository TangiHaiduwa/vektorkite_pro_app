import 'package:flutter/material.dart';
import 'package:flutter/cupertino.dart';
import 'package:go_router/go_router.dart';
import 'package:vektorkit_pro/core/routing/route_paths.dart';

class ProviderShellScreen extends StatelessWidget {
  const ProviderShellScreen({super.key, required this.child});

  final Widget child;

  int _locationToIndex(String location) {
    if (location.startsWith(RoutePaths.jobs)) return 1;
    if (location.startsWith(RoutePaths.earnings)) return 2;
    if (location.startsWith(RoutePaths.providerProfile)) return 3;
    if (location.startsWith(RoutePaths.sellProducts)) return 4;
    return 0;
  }

  String _indexToLocation(int index) {
    switch (index) {
      case 1:
        return RoutePaths.jobs;
      case 2:
        return RoutePaths.earnings;
      case 3:
        return RoutePaths.providerProfile;
      case 4:
        return RoutePaths.sellProducts;
      case 0:
      default:
        return RoutePaths.providerHome;
    }
  }

  @override
  Widget build(BuildContext context) {
    final location = GoRouterState.of(context).uri.path;
    final selectedIndex = _locationToIndex(location);
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      body: child,
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.fromLTRB(16, 0, 16, 12),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(22),
            boxShadow: const [
              BoxShadow(
                color: Color(0x14000000),
                blurRadius: 16,
                offset: Offset(0, 10),
              ),
            ],
          ),
          child: LayoutBuilder(
            builder: (context, constraints) {
              final itemWidth = (constraints.maxWidth - 16) / 5;
              final indicatorLeft = 8 + (itemWidth * selectedIndex);
              return Stack(
                children: [
                  AnimatedPositioned(
                    duration: const Duration(milliseconds: 220),
                    curve: Curves.easeOutCubic,
                    left: indicatorLeft,
                    top: 4,
                    width: itemWidth,
                    height: 46,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: colorScheme.primary.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(16),
                      ),
                    ),
                  ),
                  Row(
                    children: [
                      _NavItem(
                        label: 'Home',
                        icon: CupertinoIcons.house,
                        activeIcon: CupertinoIcons.house_fill,
                        selected: selectedIndex == 0,
                        onTap: () => context.go(_indexToLocation(0)),
                      ),
                      _NavItem(
                        label: 'Jobs',
                        icon: CupertinoIcons.briefcase,
                        activeIcon: CupertinoIcons.briefcase_fill,
                        selected: selectedIndex == 1,
                        onTap: () => context.go(_indexToLocation(1)),
                      ),
                      _NavItem(
                        label: 'Earnings',
                        icon: CupertinoIcons.creditcard,
                        activeIcon: CupertinoIcons.creditcard_fill,
                        selected: selectedIndex == 2,
                        onTap: () => context.go(_indexToLocation(2)),
                      ),
                      _NavItem(
                        label: 'Profile',
                        icon: CupertinoIcons.person,
                        activeIcon: CupertinoIcons.person_fill,
                        selected: selectedIndex == 3,
                        onTap: () => context.go(_indexToLocation(3)),
                      ),
                      _NavItem(
                        label: 'Store',
                        icon: CupertinoIcons.bag,
                        activeIcon: CupertinoIcons.bag_fill,
                        selected: selectedIndex == 4,
                        onTap: () => context.go(_indexToLocation(4)),
                      ),
                    ],
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.label,
    required this.icon,
    required this.activeIcon,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final IconData activeIcon;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final color = selected ? colorScheme.primary : colorScheme.onSurfaceVariant;
    return Expanded(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: SizedBox(
          height: 54,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(selected ? activeIcon : icon, size: 22, color: color),
              const SizedBox(height: 2),
              Text(
                label,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: color,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
