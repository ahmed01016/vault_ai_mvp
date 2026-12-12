import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';

import 'kv_store.dart';

/// One thing that happened to the vault, kept on this device only.
class ActivityEvent {
  ActivityEvent({required this.kind, required this.at});

  final String kind; // unlock, create, lock, backup, restore, password
  final DateTime at;

  Map<String, dynamic> toJson() => {'kind': kind, 'at': at.toUtc().toIso8601String()};

  static ActivityEvent fromJson(Map<String, dynamic> json) => ActivityEvent(
    kind: (json['kind'] as String?) ?? 'unlock',
    at: DateTime.tryParse((json['at'] as String?) ?? '')?.toLocal() ?? DateTime.now(),
  );
}

/// A browser or device that has opened this vault.
class DeviceRecord {
  DeviceRecord({
    required this.id,
    required this.name,
    required this.platform,
    required this.firstSeen,
    required this.lastSeen,
  });

  final String id;
  final String name;
  final String platform;
  final DateTime firstSeen;
  DateTime lastSeen;

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'platform': platform,
    'firstSeen': firstSeen.toUtc().toIso8601String(),
    'lastSeen': lastSeen.toUtc().toIso8601String(),
  };

  static DeviceRecord fromJson(Map<String, dynamic> json) => DeviceRecord(
    id: (json['id'] as String?) ?? '',
    name: (json['name'] as String?) ?? 'Device',
    platform: (json['platform'] as String?) ?? '',
    firstSeen: DateTime.tryParse((json['firstSeen'] as String?) ?? '')?.toLocal() ?? DateTime.now(),
    lastSeen: DateTime.tryParse((json['lastSeen'] as String?) ?? '')?.toLocal() ?? DateTime.now(),
  );
}

/// A message sent from the contact form. Stored on this device until cloud
/// sync exists, so nothing is lost while the visitor is here.
class ContactMessage {
  ContactMessage({
    required this.id,
    required this.name,
    required this.contact,
    required this.body,
    required this.at,
  });

  final String id;
  final String name;
  final String contact;
  final String body;
  final DateTime at;

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'contact': contact,
    'body': body,
    'at': at.toUtc().toIso8601String(),
  };

  static ContactMessage fromJson(Map<String, dynamic> json) => ContactMessage(
    id: (json['id'] as String?) ?? '',
    name: (json['name'] as String?) ?? '',
    contact: (json['contact'] as String?) ?? '',
    body: (json['body'] as String?) ?? '',
    at: DateTime.tryParse((json['at'] as String?) ?? '')?.toLocal() ?? DateTime.now(),
  );
}

/// Local, non-secret records: activity log, device list, contact messages and
/// the time of the last backup. None of it is sensitive enough for the
/// encrypted envelope, and all of it is real state rather than a placeholder.
class LocalRecords {
  LocalRecords(this._store);

  final KeyValueStore _store;

  static const String _kActivity = 'va.activity.v1';
  static const String _kDevices = 'va.devices.v1';
  static const String _kMessages = 'va.messages.v1';
  static const String _kLastBackup = 'va.lastbackup.v1';
  static const String _kDeviceId = 'va.deviceid.v1';

  final List<ActivityEvent> activity = [];
  final List<DeviceRecord> devices = [];
  final List<ContactMessage> messages = [];
  DateTime? lastBackupAt;
  String deviceId = '';

  Future<void> load() async {
    activity
      ..clear()
      ..addAll(_decode(await _store.read(_kActivity)).map(ActivityEvent.fromJson));
    devices
      ..clear()
      ..addAll(_decode(await _store.read(_kDevices)).map(DeviceRecord.fromJson));
    messages
      ..clear()
      ..addAll(_decode(await _store.read(_kMessages)).map(ContactMessage.fromJson));
    lastBackupAt = DateTime.tryParse((await _store.read(_kLastBackup)) ?? '')?.toLocal();
    deviceId = (await _store.read(_kDeviceId)) ?? '';
    if (deviceId.isEmpty) {
      deviceId = _newId('dev');
      await _store.write(_kDeviceId, deviceId);
    }
  }

  static List<Map<String, dynamic>> _decode(String? raw) {
    if (raw == null || raw.isEmpty) return const [];
    try {
      final list = jsonDecode(raw);
      if (list is! List) return const [];
      return list.whereType<Map>().map((item) => item.cast<String, dynamic>()).toList();
    } catch (_) {
      return const [];
    }
  }

  static String _newId(String prefix) {
    final random = Random();
    return '$prefix-${DateTime.now().millisecondsSinceEpoch.toRadixString(36)}'
        '-${random.nextInt(1 << 22).toRadixString(36)}';
  }

  Future<void> addEvent(String kind) async {
    activity.insert(0, ActivityEvent(kind: kind, at: DateTime.now()));
    if (activity.length > 60) activity.removeRange(60, activity.length);
    await _store.write(_kActivity, jsonEncode(activity.map((e) => e.toJson()).toList()));
  }

  Future<void> markBackup() async {
    lastBackupAt = DateTime.now();
    await _store.write(_kLastBackup, lastBackupAt!.toUtc().toIso8601String());
    await addEvent('backup');
  }

  /// Records this browser/device in the device list, creating it on first use.
  Future<void> touchDevice() async {
    final platform = kIsWeb ? 'web' : defaultTargetPlatform.name;
    final name = kIsWeb ? 'Web browser' : _deviceName(platform);
    final index = devices.indexWhere((d) => d.id == deviceId);
    if (index == -1) {
      devices.insert(
        0,
        DeviceRecord(
          id: deviceId,
          name: name,
          platform: platform,
          firstSeen: DateTime.now(),
          lastSeen: DateTime.now(),
        ),
      );
    } else {
      devices[index].lastSeen = DateTime.now();
    }
    await _store.write(_kDevices, jsonEncode(devices.map((d) => d.toJson()).toList()));
  }

  static String _deviceName(String platform) {
    switch (platform) {
      case 'iOS':
        return 'iPhone';
      case 'android':
        return 'Android phone';
      case 'macOS':
        return 'Mac';
      case 'windows':
        return 'Windows PC';
      case 'linux':
        return 'Linux PC';
      default:
        return 'This device';
    }
  }

  Future<ContactMessage> addMessage({
    required String name,
    required String contact,
    required String body,
  }) async {
    final message = ContactMessage(
      id: _newId('msg'),
      name: name.trim(),
      contact: contact.trim(),
      body: body.trim(),
      at: DateTime.now(),
    );
    messages.insert(0, message);
    if (messages.length > 50) messages.removeRange(50, messages.length);
    await _store.write(_kMessages, jsonEncode(messages.map((m) => m.toJson()).toList()));
    return message;
  }
}
