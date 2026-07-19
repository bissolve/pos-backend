import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_theme.dart';
import '../../../shared/widgets/date_range_filter.dart';
import '../providers/reports_provider.dart';
import 'widgets/inventory_waste_tab.dart';
import 'widgets/sales_tab.dart';
import 'widgets/staff_performance_tab.dart';

class ReportsScreen extends ConsumerWidget {
  const ReportsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final range = ref.watch(dateRangeProvider);

    return DefaultTabController(
      length: 4,
      child: Scaffold(
        backgroundColor: AppTheme.background,
        appBar: AppBar(
          title: const Text('Reports & Analytics'),
          bottom: const TabBar(
            isScrollable: true,
            tabs: [
              Tab(text: 'Sales'),
              Tab(text: 'Waiter Performance'),
              Tab(text: 'Delivery Performance'),
              Tab(text: 'Inventory / Waste'),
            ],
          ),
        ),
        body: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
              child: DateRangeFilter(
                range: range,
                onChanged: (r) => ref.read(dateRangeProvider.notifier).state = r,
              ),
            ),
            Expanded(
              child: TabBarView(
                children: [
                  const SalesTab(),
                  StaffPerformanceTab(
                    provider: waiterPerformanceProvider,
                    emptyMessage: 'No waiter-assigned orders in this range',
                    icon: Icons.room_service_outlined,
                  ),
                  StaffPerformanceTab(
                    provider: deliveryPerformanceProvider,
                    emptyMessage:
                        'No delivery-boy-assigned orders in this range',
                    icon: Icons.delivery_dining,
                  ),
                  const InventoryWasteTab(),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
