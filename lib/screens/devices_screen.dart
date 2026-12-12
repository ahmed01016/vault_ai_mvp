import 'package:flutter/material.dart';

import '../app/l10n.dart';
import '../app/session.dart';
import '../app/theme.dart';
import '../widgets/ui.dart';

class DevicesScreen extends StatelessWidget {
  const DevicesScreen({super.key, required this.session});

  final Session session;

  @override
  Widget build(BuildContext context) {
    final p = context.p;
    final devices = session.records.devices;
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(gradient: p.screenGradient),
        child: SafeArea(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
            children: [
              Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.of(context).pop(),
                    icon: Icon(Icons.arrow_back_rounded, size: 22, color: p.text),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    context.t('devicesTitle'),
                    style: TextStyle(fontSize: 19, fontWeight: FontWeight.w700, color: p.text),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              GlassCard(
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    Icon(Icons.info_outline_rounded, size: 18, color: p.primary),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        context.t('localOnlyNote'),
                        style: TextStyle(fontSize: 11.5, height: 1.55, color: p.textDim),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              if (devices.isEmpty)
                EmptyState(
                  icon: Icons.devices_other_rounded,
                  title: context.t('noDevices'),
                  subtitle: context.t('noDevicesSub'),
                )
              else
                ...devices.map((device) {
                  final isCurrent = device.id == session.records.deviceId;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: GlassCard(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
                      child: Row(
                        children: [
                          Container(
                            width: 38,
                            height: 38,
                            decoration: BoxDecoration(
                              color: p.primary.withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(
                              device.platform == 'web' ? Icons.public_rounded : Icons.phone_iphone_rounded,
                              size: 19,
                              color: p.primary,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  device.name,
                                  style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600, color: p.text),
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  '${context.t('lastSeen')}: ${_stamp(device.lastSeen)}',
                                  style: TextStyle(fontSize: 11, color: p.textDim),
                                ),
                              ],
                            ),
                          ),
                          if (isCurrent)
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: p.success.withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                context.t('thisDevice'),
                                style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: p.success),
                              ),
                            ),
                        ],
                      ),
                    ),
                  );
                }),
            ],
          ),
        ),
      ),
    );
  }
}

String _stamp(DateTime value) {
  final now = DateTime.now();
  final diff = now.difference(value);
  if (diff.inMinutes < 1) return 'now';
  if (diff.inMinutes < 60) return '${diff.inMinutes}m';
  if (diff.inHours < 24) return '${diff.inHours}h';
  return '${diff.inDays}d';
}
