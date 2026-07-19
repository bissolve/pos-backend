import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/backend_sync_provider.dart';
import '../services/backend_setup_service.dart';

class BackendConnectDialog extends ConsumerStatefulWidget {
  const BackendConnectDialog({super.key});

  @override
  ConsumerState<BackendConnectDialog> createState() =>
      _BackendConnectDialogState();
}

class _BackendConnectDialogState extends ConsumerState<BackendConnectDialog> {
  final _formKey = GlobalKey<FormState>();
  final _urlCtrl =
      TextEditingController(text: 'http://10.0.2.2:3000');
  final _emailCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _firstNameCtrl = TextEditingController();
  final _lastNameCtrl = TextEditingController();
  final _restaurantCtrl = TextEditingController();
  bool _obscurePassword = true;

  @override
  void dispose() {
    _urlCtrl.dispose();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    _firstNameCtrl.dispose();
    _lastNameCtrl.dispose();
    _restaurantCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final sync = ref.watch(backendSyncProvider);

    return AlertDialog(
      backgroundColor: const Color(0xFF1E1E2E),
      title: Row(
        children: [
          Icon(Icons.cloud_sync,
              color: sync.isConnected ? Colors.green : Colors.orange),
          const SizedBox(width: 8),
          Text(sync.isConnected ? 'Backend Connected' : 'Connect to Backend'),
        ],
      ),
      content: SizedBox(
        width: 400,
        child: sync.isConnected
            ? _buildConnectedView(context, sync)
            : _buildConnectForm(sync),
      ),
      actions: sync.isConnected
          ? [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Close'),
              ),
              TextButton(
                style: TextButton.styleFrom(foregroundColor: Colors.red),
                onPressed: () async {
                  await ref
                      .read(backendSyncProvider.notifier)
                      .disconnect();
                  if (context.mounted) Navigator.pop(context);
                },
                child: const Text('Disconnect'),
              ),
            ]
          : [
              TextButton(
                onPressed:
                    sync.isSyncing ? null : () => Navigator.pop(context),
                child: const Text('Cancel'),
              ),
              ElevatedButton.icon(
                onPressed: sync.isSyncing ? null : _submit,
                icon: sync.isSyncing
                    ? const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.link),
                label: const Text('Connect'),
              ),
            ],
    );
  }

  Widget _buildConnectedView(BuildContext context, BackendSyncState sync) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _infoRow(Icons.check_circle, 'Status', 'Connected', Colors.green),
        const SizedBox(height: 12),
        FutureBuilder<BackendSettings?>(
          future: BackendSetupService.loadSettings(),
          builder: (ctx, snap) {
            final s = snap.data;
            if (s == null) return const SizedBox.shrink();
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _infoRow(Icons.link, 'Server', s.baseUrl, Colors.blue),
                const SizedBox(height: 8),
                _infoRow(Icons.pending, 'Pending orders',
                    sync.pendingCount.toString(), Colors.orange),
                if (sync.lastSyncAt != null) ...[
                  const SizedBox(height: 8),
                  _infoRow(Icons.history, 'Last sync',
                      _fmt(sync.lastSyncAt!), Colors.grey),
                ],
              ],
            );
          },
        ),
        if (sync.lastMessage != null) ...[
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.green.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.green.withValues(alpha: 0.3)),
            ),
            child: Text(sync.lastMessage!,
                style: const TextStyle(color: Colors.green)),
          ),
        ],
        const SizedBox(height: 16),
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            style: ElevatedButton.styleFrom(backgroundColor: Colors.blue),
            onPressed: sync.isSyncing
                ? null
                : () => ref.read(backendSyncProvider.notifier).sync(),
            icon: sync.isSyncing
                ? const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(strokeWidth: 2),
                  )
                : const Icon(Icons.sync),
            label: Text(sync.isSyncing ? 'Syncing...' : 'Sync Now'),
          ),
        ),
      ],
    );
  }

  Widget _buildConnectForm(BackendSyncState sync) {
    return Form(
      key: _formKey,
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              'Enter your backend details. If you don\'t have an account yet, one will be created automatically.',
              style: TextStyle(color: Colors.grey, fontSize: 13),
            ),
            const SizedBox(height: 16),
            _field(_urlCtrl, 'Backend URL', Icons.link,
                hint: 'http://10.0.2.2:3000'),
            const Padding(
              padding: EdgeInsets.only(left: 4, top: 4),
              child: Text(
                'On Android emulator use 10.0.2.2 instead of localhost',
                style: TextStyle(color: Colors.white38, fontSize: 11),
              ),
            ),
            const SizedBox(height: 6),
            _field(_restaurantCtrl, 'Restaurant Name', Icons.restaurant,
                hint: 'My Restaurant'),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                    child: _field(_firstNameCtrl, 'First Name', Icons.person)),
                const SizedBox(width: 8),
                Expanded(
                    child: _field(_lastNameCtrl, 'Last Name', Icons.person)),
              ],
            ),
            const SizedBox(height: 10),
            _field(_emailCtrl, 'Email', Icons.email,
                keyboardType: TextInputType.emailAddress),
            const SizedBox(height: 10),
            TextFormField(
              controller: _passwordCtrl,
              obscureText: _obscurePassword,
              decoration: InputDecoration(
                labelText: 'Password',
                prefixIcon: const Icon(Icons.lock),
                suffixIcon: IconButton(
                  icon: Icon(_obscurePassword
                      ? Icons.visibility
                      : Icons.visibility_off),
                  onPressed: () =>
                      setState(() => _obscurePassword = !_obscurePassword),
                ),
              ),
              validator: (v) =>
                  (v == null || v.length < 6) ? 'Min 6 characters' : null,
            ),
            if (sync.lastError != null) ...[
              const SizedBox(height: 12),
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.red.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.red.withValues(alpha: 0.3)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.error_outline, color: Colors.red),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(sync.lastError!,
                          style: const TextStyle(color: Colors.red)),
                    ),
                  ],
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  TextFormField _field(
    TextEditingController ctrl,
    String label,
    IconData icon, {
    String? hint,
    TextInputType? keyboardType,
  }) {
    return TextFormField(
      controller: ctrl,
      keyboardType: keyboardType,
      decoration: InputDecoration(
        labelText: label,
        hintText: hint,
        prefixIcon: Icon(icon),
      ),
      validator: (v) => (v == null || v.trim().isEmpty) ? 'Required' : null,
    );
  }

  Widget _infoRow(IconData icon, String label, String value, Color color) {
    return Row(
      children: [
        Icon(icon, size: 16, color: color),
        const SizedBox(width: 8),
        Text('$label: ', style: const TextStyle(color: Colors.grey)),
        Expanded(
          child: Text(value,
              style: TextStyle(color: color, fontWeight: FontWeight.w500),
              overflow: TextOverflow.ellipsis),
        ),
      ],
    );
  }

  String _fmt(DateTime dt) {
    final diff = DateTime.now().difference(dt);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inHours < 1) return '${diff.inMinutes}m ago';
    if (diff.inDays < 1) return '${diff.inHours}h ago';
    return '${diff.inDays}d ago';
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    await ref.read(backendSyncProvider.notifier).connect(
          baseUrl: _urlCtrl.text.trim(),
          email: _emailCtrl.text.trim(),
          password: _passwordCtrl.text,
          firstName: _firstNameCtrl.text.trim(),
          lastName: _lastNameCtrl.text.trim(),
          restaurantName: _restaurantCtrl.text.trim(),
        );
    if (mounted && ref.read(backendSyncProvider).isConnected) {
      Navigator.pop(context);
    }
  }
}
