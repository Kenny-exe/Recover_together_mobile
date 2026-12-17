import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../api/device_api.dart';
import '../api/dto.dart';
import '../theme/app_theme.dart';
import '../widgets/app_widgets.dart';

IconData _iconForPlatform(DevicePlatform? platform) => switch (platform) {
      DevicePlatform.ios => Icons.phone_iphone_outlined,
      DevicePlatform.android => Icons.phone_android_outlined,
      null => Icons.devices_other_outlined,
    };

/// Registered push devices (GET /users/me/devices): masked token previews,
/// active state, and removal.
class DevicesScreen extends StatefulWidget {
  const DevicesScreen({super.key});

  @override
  State<DevicesScreen> createState() => _DevicesScreenState();
}

class _DevicesScreenState extends State<DevicesScreen> {
  List<Device> _devices = const [];
  bool _loading = true;
  String? _error;
  final Set<int> _removing = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final devices = await context.read<DeviceApi>().list();
      if (!mounted) return;
      setState(() {
        _devices = devices;
        _loading = false;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e.message;
        _loading = false;
      });
    }
  }

  Future<void> _remove(Device device) async {
    final id = device.id;
    if (id == null) return;
    setState(() => _removing.add(id));
    try {
      await context.read<DeviceApi>().remove(id);
      if (!mounted) return;
      setState(() {
        _removing.remove(id);
        _devices = _devices.where((d) => d.id != id).toList();
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() => _removing.remove(id));
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = context.appColors;

    return Scaffold(
      appBar: AppBar(title: const Text('Devices')),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : RefreshIndicator(
              onRefresh: _load,
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
                children: [
                  const SectionHeader(
                    title: 'Push devices',
                    subtitle:
                        'Devices that receive push notifications for your '
                        'account. Removing a device stops its pushes.',
                  ),
                  const SizedBox(height: 14),
                  if (_error != null)
                    ErrorRetryCard(message: _error!, onRetry: _load)
                  else if (_devices.isEmpty)
                    SurfaceCard(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24,
                        vertical: 34,
                      ),
                      child: Column(
                        children: [
                          Container(
                            width: 56,
                            height: 56,
                            decoration: BoxDecoration(
                              color: colors.surfaceSubtle,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              Icons.phonelink_off_outlined,
                              size: 28,
                              color: colors.textSecondary,
                            ),
                          ),
                          const SizedBox(height: 14),
                          Text(
                            'No devices registered.',
                            style: theme.textTheme.titleMedium,
                          ),
                          const SizedBox(height: 6),
                          Text(
                            'This build does not have push configured — '
                            'device registration starts automatically '
                            'once FCM is available.',
                            style: theme.textTheme.bodySmall,
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    )
                  else
                    for (final device in _devices) ...[
                      SurfaceCard(
                        padding: const EdgeInsets.all(14),
                        child: Row(
                          children: [
                            Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                color: theme.colorScheme.primaryContainer,
                                borderRadius: BorderRadius.circular(13),
                              ),
                              child: Icon(
                                _iconForPlatform(device.platform),
                                color: theme.colorScheme.primary,
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    device.deviceName.isEmpty
                                        ? 'Unnamed device'
                                        : device.deviceName,
                                    style: theme.textTheme.titleSmall,
                                  ),
                                  const SizedBox(height: 4),
                                  Wrap(
                                    spacing: 8,
                                    runSpacing: 6,
                                    crossAxisAlignment:
                                        WrapCrossAlignment.center,
                                    children: [
                                      if ((device.tokenPreview ?? '')
                                          .isNotEmpty)
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 3,
                                          ),
                                          decoration: BoxDecoration(
                                            color: colors.surfaceSubtle,
                                            borderRadius:
                                                BorderRadius.circular(6),
                                          ),
                                          child: Text(
                                            device.tokenPreview!,
                                            style: theme.textTheme.bodySmall
                                                ?.copyWith(
                                              fontFamily: 'monospace',
                                              fontSize: 11,
                                            ),
                                          ),
                                        ),
                                      StatusPill(
                                        label: device.active == false
                                            ? 'Inactive'
                                            : 'Active',
                                        foreground: device.active == false
                                            ? theme.colorScheme.error
                                            : colors.successAccent,
                                        background: device.active == false
                                            ? theme.colorScheme.errorContainer
                                            : colors.successSurface,
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            if (_removing.contains(device.id))
                              const SizedBox(
                                width: 20,
                                height: 20,
                                child:
                                    CircularProgressIndicator(strokeWidth: 2),
                              )
                            else
                              IconButton(
                                tooltip: 'Remove device',
                                icon: const Icon(Icons.delete_outline_rounded),
                                onPressed: () => _remove(device),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 10),
                    ],
                ],
              ),
            ),
    );
  }
}
