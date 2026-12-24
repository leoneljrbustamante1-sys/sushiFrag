import 'dart:io';
import 'package:flutter/services.dart';

class CommandResult {
  const CommandResult({
    required this.exitCode,
    required this.stdout,
    required this.stderr,
  });

  final int exitCode;
  final String stdout;
  final String stderr;

  bool get succeeded => exitCode == 0;
  String get combined => [stdout.trim(), stderr.trim()]
      .where((value) => value.isNotEmpty)
      .join('\n');
}

class DeviceService {
  static const MethodChannel _androidBridge = MethodChannel('teahack/root_access');
  static const _timeout = Duration(seconds: 15);

  Future<CommandResult> _run(
    String executable,
    List<String> arguments, {
    Duration timeout = _timeout,
  }) async {
    try {
      final result = await Process.run(
        executable,
        arguments,
        runInShell: false,
      ).timeout(timeout);
      return CommandResult(
        exitCode: result.exitCode,
        stdout: result.stdout.toString(),
        stderr: result.stderr.toString(),
      );
    } on ProcessException catch (error) {
      return CommandResult(
        exitCode: -1,
        stdout: '',
        stderr: 'Unable to start $executable: ${error.message}',
      );
    } on Exception catch (error) {
      return CommandResult(
        exitCode: -1,
        stdout: '',
        stderr: 'Command failed: $error',
      );
    }
  }

  bool get isAndroid => Platform.isAndroid;
  bool get isDesktop =>
      Platform.isWindows || Platform.isLinux || Platform.isMacOS;

  Future<CommandResult> adbVersion() => _run('adb', const ['version']);

  Future<CommandResult> listDevices() =>
      _run('adb', const ['devices', '-l']);

  Future<CommandResult> deviceIdentity(String serial) =>
      _run('adb', ['-s', serial, 'shell', 'id']);

  Future<CommandResult> androidRelease(String serial) =>
      _run('adb', ['-s', serial, 'shell', 'getprop', 'ro.build.version.release']);

  Future<CommandResult> androidFingerprint(String serial) =>
      _run('adb', ['-s', serial, 'shell', 'getprop', 'ro.build.fingerprint']);

  Future<CommandResult> rootIdentityOverAdb(String serial) =>
      _run('adb', ['-s', serial, 'shell', 'su', '-c', 'id']);

  Future<CommandResult> rootManagerPackages(String serial) async {
    final result = await _run('adb', [
      '-s', serial, 'shell', 'pm', 'list', 'packages',
    ]);
    if (!result.succeeded) return result;
    final matches = result.stdout
        .split('\\n')
        .where((line) => RegExp(r'magisk|kernelsu|apatch', caseSensitive: false)
            .hasMatch(line))
        .join('\\n');
    return CommandResult(
      exitCode: 0,
      stdout: matches,
      stderr: result.stderr,
    );
  }

  Future<CommandResult> rebootNormally(String serial) =>
      _run('adb', ['-s', serial, 'reboot']);

  /// On Android, this asks the installed superuser manager to authorize
  /// this app's `su` request. It does not install su or gain privileges
  /// through an exploit. The manager may deny the request or time it out.
  Future<CommandResult> requestExistingRootForIdentity() async {
    if (!Platform.isAndroid) {
      return const CommandResult(
        exitCode: -1,
        stdout: '',
        stderr: 'Direct su requests are available only when this app runs on Android.',
      );
    }
    try {
      final result = await _androidBridge.invokeMapMethod<String, dynamic>(
        'requestRootIdentity',
      );
      return CommandResult(
        exitCode: (result?['exitCode'] as int?) ?? -1,
        stdout: (result?['stdout'] ?? '').toString(),
        stderr: (result?['stderr'] ?? '').toString(),
      );
    } on PlatformException catch (error) {
      return CommandResult(
        exitCode: -1, stdout: '', stderr: error.message ?? error.code,
      );
    }
  }

  Future<CommandResult> localAndroidProperties() async {
    if (!Platform.isAndroid) {
      return const CommandResult(
        exitCode: -1,
        stdout: '',
        stderr: 'Local Android properties are available only on Android.',
      );
    }
    try {
      final value = await _androidBridge.invokeMethod<String>('androidRelease');
      return CommandResult(exitCode: 0, stdout: value ?? 'Unknown', stderr: '');
    } on PlatformException catch (error) {
      return CommandResult(exitCode: -1, stdout: '', stderr: error.message ?? error.code);
    }
  }

  Future<CommandResult> localRootManagerCheck() async {
    if (!Platform.isAndroid) {
      return const CommandResult(
        exitCode: -1,
        stdout: '',
        stderr: 'Run this check on an Android device.',
      );
    }
    try {
      final value = await _androidBridge.invokeMethod<String>('rootManagerPackages');
      return CommandResult(exitCode: 0, stdout: value ?? '', stderr: '');
    } on PlatformException catch (error) {
      return CommandResult(exitCode: -1, stdout: '', stderr: error.message ?? error.code);
    }
  }
}
