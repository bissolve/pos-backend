import 'package:drift/drift.dart' show Value;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/database/app_database.dart';
import '../../../core/theme/app_theme.dart';
import '../../../main.dart';
import '../providers/staff_provider.dart';

class StaffScreen extends ConsumerStatefulWidget {
  const StaffScreen({super.key});

  @override
  ConsumerState<StaffScreen> createState() => _StaffScreenState();
}

class _StaffScreenState extends ConsumerState<StaffScreen> {
  String? _filterRole;

  @override
  Widget build(BuildContext context) {
    final staffAsync = ref.watch(staffStreamProvider);

    return Scaffold(
      backgroundColor: AppTheme.background,
      appBar: AppBar(
        title: const Text('Staff'),
        actions: [
          TextButton.icon(
            icon: const Icon(Icons.person_add_alt_1, size: 18),
            label: const Text('Add Staff'),
            onPressed: () => _showAddEdit(context),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: staffAsync.when(
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('$e')),
        data: (staff) {
          final filtered = _filterRole == null
              ? staff
              : staff.where((s) => s.role == _filterRole).toList();

          return Column(
            children: [
              // Role filter chips
              SizedBox(
                height: 48,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  children: [
                    FilterChip(
                      label: const Text('All'),
                      selected: _filterRole == null,
                      onSelected: (_) => setState(() => _filterRole = null),
                    ),
                    const SizedBox(width: 6),
                    FilterChip(
                      label: const Text('Waiters'),
                      selected: _filterRole == 'waiter',
                      onSelected: (_) =>
                          setState(() => _filterRole = 'waiter'),
                    ),
                    const SizedBox(width: 6),
                    FilterChip(
                      label: const Text('Delivery'),
                      selected: _filterRole == 'delivery_boy',
                      onSelected: (_) =>
                          setState(() => _filterRole = 'delivery_boy'),
                    ),
                  ],
                ),
              ),
              const Divider(height: 1),
              if (filtered.isEmpty)
                const Expanded(
                  child: Center(
                    child: Text('No staff yet',
                        style: TextStyle(color: Colors.white38)),
                  ),
                )
              else
                Expanded(
                  child: ListView.separated(
                    itemCount: filtered.length,
                    separatorBuilder: (_, __) =>
                        const Divider(height: 1, indent: 20, endIndent: 20),
                    itemBuilder: (ctx, i) => _StaffRow(member: filtered[i]),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }

  void _showAddEdit(BuildContext context, {StaffMember? existing}) {
    final nameCtrl = TextEditingController(text: existing?.name ?? '');
    final phoneCtrl = TextEditingController(text: existing?.phone ?? '');
    String role = existing?.role ?? 'waiter';

    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: AppTheme.surface,
        title: Text(existing == null ? 'Add Staff' : 'Edit Staff'),
        content: StatefulBuilder(
          builder: (ctx, setState) => SizedBox(
            width: 340,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameCtrl,
                  decoration: const InputDecoration(labelText: 'Name'),
                ),
                const SizedBox(height: 10),
                TextField(
                  controller: phoneCtrl,
                  keyboardType: TextInputType.phone,
                  decoration:
                      const InputDecoration(labelText: 'Phone (optional)'),
                ),
                const SizedBox(height: 10),
                DropdownButtonFormField<String>(
                  initialValue: role,
                  dropdownColor: AppTheme.surfaceVariant,
                  decoration: const InputDecoration(labelText: 'Role'),
                  items: const [
                    DropdownMenuItem(value: 'waiter', child: Text('Waiter')),
                    DropdownMenuItem(
                        value: 'delivery_boy',
                        child: Text('Delivery Boy')),
                  ],
                  onChanged: (v) => setState(() => role = v!),
                ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Cancel')),
          ElevatedButton(
            onPressed: () async {
              if (nameCtrl.text.trim().isEmpty) return;
              final db = ref.read(dbProvider);
              final phone =
                  phoneCtrl.text.trim().isEmpty ? null : phoneCtrl.text.trim();
              if (existing == null) {
                await db.staffDao.insertStaff(
                  StaffCompanion.insert(
                    name: nameCtrl.text.trim(),
                    phone: Value(phone),
                    role: role,
                  ),
                );
              } else {
                await db.staffDao.updateStaff(
                  StaffCompanion(
                    id: Value(existing.id),
                    name: Value(nameCtrl.text.trim()),
                    phone: Value(phone),
                    role: Value(role),
                    isActive: Value(existing.isActive),
                  ),
                );
              }
              if (ctx.mounted) Navigator.pop(ctx);
            },
            child: Text(existing == null ? 'Add' : 'Save'),
          ),
        ],
      ),
    );
  }
}

class _StaffRow extends ConsumerWidget {
  final StaffMember member;
  const _StaffRow({required this.member});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isWaiter = member.role == 'waiter';
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: (isWaiter ? AppTheme.primary : AppTheme.secondary)
                  .withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(
              isWaiter ? Icons.room_service_outlined : Icons.delivery_dining,
              color: isWaiter ? AppTheme.primary : AppTheme.secondary,
              size: 20,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(member.name,
                    style: const TextStyle(
                        fontWeight: FontWeight.w600, fontSize: 14)),
                Text(
                  [
                    isWaiter ? 'Waiter' : 'Delivery Boy',
                    if (member.phone != null) member.phone!,
                  ].join(' • '),
                  style:
                      const TextStyle(color: Colors.white54, fontSize: 12),
                ),
              ],
            ),
          ),
          Switch(
            value: member.isActive,
            onChanged: (v) =>
                ref.read(dbProvider).staffDao.setActive(member.id, v),
          ),
        ],
      ),
    );
  }
}
