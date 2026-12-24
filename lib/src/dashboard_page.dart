import 'dart:io';
import 'package:flutter/material.dart';
import 'device_service.dart';

class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key});

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  final DeviceService _service = DeviceService();
  final List<String> _log = [];
  String _adbStatus = 'Not checked';
  String _deviceOutput = 'No device selected';
  String _rootOutput = 'Not checked';
  String _managerOutput = 'Not checked';
  String? _serial;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _log.add('Ready. Root requests use an existing superuser manager only.');
  }

  void _write(String message) {
    if (!mounted) return;
    setState(() {
      _log.insert(0, '${DateTime.now().toIso8601String()}  $message');
      if (_log.length > 150) _log.removeLast();
    });
  }

  Future<void> _task(
    String label,
    Future<CommandResult> Function() action,
    void Function(CommandResult) onResult,
  ) async {
    if (_busy) return;
    setState(() => _busy = true);
    _write('$label started');
    try {
      final result = await action();
      if (!mounted) return;
      onResult(result);
      _write('$label completed (exit ${result.exitCode})');
    } catch (error) {
      _write('$label error: $error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _checkAdb() => _task('ADB version', _service.adbVersion, (r) {
        setState(() => _adbStatus = r.succeeded ? r.stdout.trim() : r.combined);
      });

  Future<void> _scanDevices() =>
      _task('ADB device scan', _service.listDevices, (r) {
        String? found;
        for (final line in r.stdout.split('\n')) {
          final parts = line.trim().split(RegExp(r'\s+'));
          if (parts.length >= 2 && parts[1] == 'device') {
            found = parts.first;
            break;
          }
        }
        setState(() {
          _serial = found;
          _deviceOutput = r.combined.isEmpty ? 'No ADB output' : r.combined;
          _rootOutput = found == null
              ? 'No authorized device selected'
              : 'Device selected. Run the root check.';
        });
      });

  Future<void> _checkRoot() {
    final serial = _serial;
    if (serial == null) {
      _write('No authorized ADB device. Connect and authorize a device first.');
      return Future.value();
    }
    return _task('Existing root check', () => _service.rootIdentityOverAdb(serial),
        (r) {
      setState(() {
        _rootOutput = r.succeeded
            ? 'AUTHORIZED ROOT ACCESS CONFIRMED\n${r.combined}'
            : 'ROOT NOT AVAILABLE OR NOT AUTHORIZED\n${r.combined}';
      });
    });
  }

  Future<void> _requestLocalRoot() =>
      _task('Local superuser authorization', _service.requestExistingRootForIdentity,
          (r) {
        setState(() {
          _rootOutput = r.succeeded
              ? 'ROOT ACCESS CONFIRMED\n${r.combined}'
              : 'ROOT REQUEST FAILED OR WAS DENIED\n${r.combined}';
        });
      });

  Future<void> _checkManager() async {
    if (_service.isAndroid) {
      await _task('Root manager package check',
          _service.localRootManagerCheck, (r) {
        setState(() => _managerOutput = r.combined.isEmpty
            ? 'No matching manager package was reported.'
            : r.combined);
      });
      return;
    }
    final serial = _serial;
    if (serial == null) {
      _write('Connect an Android device through ADB first.');
      return;
    }
    await _task('Root manager package check',
        () => _service.rootManagerPackages(serial), (r) {
      setState(() => _managerOutput = r.combined.isEmpty
          ? 'No matching manager package was reported.'
          : r.combined);
    });
  }

  Future<void> _checkIdentity() async {
    final serial = _serial;
    if (serial == null) return;
    await _task('Device identity', () => _service.deviceIdentity(serial),
        (r) => setState(() => _deviceOutput = r.combined));
  }

  Future<void> _checkRelease() async {
    if (_service.isAndroid) {
      await _task('Android release', _service.localAndroidProperties,
          (r) => _write('Android release: ${r.combined}'));
      return;
    }
    final serial = _serial;
    if (serial == null) return;
    await _task('Android release', () => _service.androidRelease(serial),
        (r) => _write('Android release: ${r.combined}'));
  }

  Future<void> _reboot() async {
    final serial = _serial;
    if (serial == null) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reboot Android device?'),
        content: const Text('This sends a normal ADB reboot command.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Reboot'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await _task('Normal reboot', () => _service.rebootNormally(serial), (r) {
      _write(r.succeeded ? 'Reboot request sent.' : r.combined);
    });
  }

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    final android = _service.isAndroid;
    return Scaffold(
      appBar: AppBar(
        title: const Text('TEAHACK // TEMP ROOT MANAGER'),
        actions: [
          IconButton(
            tooltip: 'Clear activity log',
            onPressed: () => setState(_log.clear),
            icon: const Icon(Icons.delete_sweep_outlined),
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                border: Border.all(color: accent.withOpacity(.7)),
                borderRadius: BorderRadius.circular(16),
                color: const Color(0xFF0A150D),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('SYSTEM STATUS',
                      style: TextStyle(color: accent, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 8),
                  Text('Host OS: ${Platform.operatingSystem}'),
                  Text('Mode: ${android ? "On-device Android" : "Desktop ADB companion"}'),
                  Text('ADB target: ${_serial ?? (android ? "Local device" : "None")}'),
                  if (_busy) const LinearProgressIndicator(),
                ],
              ),
            ),
            const SizedBox(height: 14),
            _section('ROOT ACCESS', [
              Text(android
                  ? 'Request an identity check through the installed superuser manager. A permission prompt may appear.'
                  : 'Connect an Android device with USB debugging enabled. The installed device superuser manager decides whether ADB su access is allowed.'),
              if (android)
                _action('REQUEST EXISTING ROOT ACCESS', _requestLocalRoot)
              else ...[
                _action('CHECK ADB INSTALLATION', _checkAdb),
                _action('SCAN ANDROID DEVICES', _scanDevices),
                _action('REQUEST ROOT IDENTITY CHECK', _checkRoot,
                    enabled: _serial != null),
              ],
              SelectableText(_rootOutput),
            ]),
            _section('ROOT MANAGER DETECTION', [
              const Text('Checks package listings for common root-manager families. Detection alone does not prove root is active.'),
              _action('DETECT MAGISK / KERNELSU / APATCH', _checkManager,
                  enabled: android || _serial != null),
              SelectableText(_managerOutput),
            ]),
            _section('DEVICE DIAGNOSTICS', [
              if (!android)
                _action('READ DEVICE IDENTITY', _checkIdentity,
                    enabled: _serial != null),
              _action('READ ANDROID VERSION', _checkRelease,
                  enabled: android || _serial != null),
              SelectableText(_deviceOutput),
              if (!android)
                OutlinedButton.icon(
                  onPressed: _serial == null || _busy ? null : _reboot,
                  icon: const Icon(Icons.restart_alt),
                  label: const Text('Reboot normally'),
                ),
            ]),
            _section('ACTIVITY LOG', [
              if (_log.isEmpty) const Text('No activity yet.'),
              ..._log.take(40).map((line) => Padding(
                    padding: const EdgeInsets.only(bottom: 5),
                    child: SelectableText(line,
                        style: const TextStyle(
                            fontFamily: 'monospace', fontSize: 11)),
                  )),
            ]),
            Text('ADB: $_adbStatus',
                style: const TextStyle(fontSize: 11, color: Colors.white60)),
            const SizedBox(height: 8),
            const Text(
              'Root availability is device- and firmware-specific. This app can request access from an already-installed, user-approved su manager; it cannot create universal temporary root or bypass Android security.',
              style: TextStyle(fontSize: 11, color: Colors.white54),
            ),
          ],
        ),
      ),
    );
  }

  Widget _action(String label, VoidCallback action, {bool enabled = true}) =>
      Padding(
        padding: const EdgeInsets.only(bottom: 8),
        child: OutlinedButton(
          onPressed: (!enabled || _busy) ? null : action,
          child: Text(label),
        ),
      );

  Widget _section(String title, List<Widget> children) => Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title,
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.primary,
                    fontWeight: FontWeight.bold,
                  )),
              const SizedBox(height: 12),
              ...children,
            ],
          ),
        ),
      );
}
