import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../core/database/app_database.dart';
import '../../../core/theme/app_theme.dart';
import '../../../main.dart';
import '../../tables/presentation/tables_screen.dart';
import '../../ordering/presentation/orders_list_screen.dart';
import '../../menu/presentation/menu_screen.dart';
import '../../inventory/presentation/inventory_screen.dart';
import '../../kds/presentation/kds_screen.dart';
import '../../notifications/presentation/new_order_banner.dart';
import '../../printing/presentation/printer_settings_screen.dart';
import '../../printing/providers/printer_provider.dart';
import '../../reports/presentation/reports_screen.dart';
import '../../staff/presentation/staff_screen.dart';

class HomeScreen extends ConsumerStatefulWidget {
  final Widget child;
  const HomeScreen({super.key, required this.child});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  int _selectedIndex = 0;

  static const _destinations = [
    (icon: Icons.table_bar_rounded, label: 'Tables', path: '/tables'),
    (icon: Icons.receipt_long_rounded, label: 'Orders', path: '/orders'),
    (icon: Icons.restaurant_menu_rounded, label: 'Menu', path: '/menu'),
    (icon: Icons.inventory_2_rounded, label: 'Inventory', path: '/inventory'),
    (icon: Icons.kitchen_rounded, label: 'Kitchen', path: '/kds'),
    (icon: Icons.bar_chart_rounded, label: 'Reports', path: '/reports'),
    (icon: Icons.badge_rounded, label: 'Staff', path: '/staff'),
  ];

  static const _screens = <Widget>[
    TablesScreen(),
    OrdersListScreen(),
    MenuScreen(),
    InventoryScreen(),
    KdsScreen(),
    ReportsScreen(),
    StaffScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    final db = ref.watch(dbProvider);

    return Scaffold(
      body: NewOrderBannerOverlay(
        child: Row(
          children: [
            _SideNav(
              selected: _selectedIndex,
              onSelect: (i) => setState(() => _selectedIndex = i),
              db: db,
            ),
            Expanded(child: _screens[_selectedIndex]),
          ],
        ),
      ),
    );
  }
}

class _SideNav extends ConsumerWidget {
  final int selected;
  final ValueChanged<int> onSelect;
  final AppDatabase db;

  const _SideNav(
      {required this.selected, required this.onSelect, required this.db});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final destinations = [
      (icon: Icons.table_bar_rounded, label: 'Tables'),
      (icon: Icons.receipt_long_rounded, label: 'Orders'),
      (icon: Icons.restaurant_menu_rounded, label: 'Menu'),
      (icon: Icons.inventory_2_rounded, label: 'Inventory'),
      (icon: Icons.kitchen_rounded, label: 'Kitchen'),
      (icon: Icons.bar_chart_rounded, label: 'Reports'),
      (icon: Icons.badge_rounded, label: 'Staff'),
    ];

    return Container(
      width: 76,
      color: AppTheme.surfaceVariant,
      child: Column(
        children: [
          const SizedBox(height: 16),
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppTheme.primary,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.restaurant, color: Colors.white, size: 22),
          ),
          const SizedBox(height: 24),
          const Divider(height: 1),
          const SizedBox(height: 8),
          ...List.generate(destinations.length, (i) {
            final dest = destinations[i];
            final isSelected = selected == i;
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 3, horizontal: 8),
              child: Tooltip(
                message: dest.label,
                preferBelow: false,
                child: GestureDetector(
                  onTap: () => onSelect(i),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 150),
                    width: 56,
                    height: 52,
                    decoration: BoxDecoration(
                      color: isSelected
                          ? AppTheme.primary.withValues(alpha: 0.2)
                          : Colors.transparent,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          dest.icon,
                          size: 22,
                          color: isSelected
                              ? AppTheme.primary
                              : Colors.white38,
                        ),
                        const SizedBox(height: 3),
                        Text(
                          dest.label,
                          style: TextStyle(
                            fontSize: 9,
                            fontWeight: isSelected
                                ? FontWeight.w700
                                : FontWeight.normal,
                            color: isSelected
                                ? AppTheme.primary
                                : Colors.white38,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            );
          }),
          const Spacer(),
          Consumer(
            builder: (context, ref, _) {
              final printer = ref.watch(printerProvider);
              return IconButton(
                icon: Icon(
                  printer.connected ? Icons.print : Icons.print_outlined,
                  color: printer.connected
                      ? AppTheme.secondary
                      : Colors.white38,
                  size: 20,
                ),
                tooltip: 'Printer Settings',
                onPressed: () => Navigator.of(context).push(
                    MaterialPageRoute(
                        builder: (_) => const PrinterSettingsScreen())),
              );
            },
          ),
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: IconButton(
              icon: const Icon(Icons.logout_rounded,
                  color: Colors.white38, size: 20),
              tooltip: 'Log Out',
              onPressed: () => context.go('/login'),
            ),
          ),
        ],
      ),
    );
  }
}
