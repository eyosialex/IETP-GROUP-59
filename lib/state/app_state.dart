import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../l10n/app_strings.dart';
import '../services/node_mcu_service.dart';

export '../services/node_mcu_service.dart' show OperatingMode;

@immutable
class SmartFacadeState {
  const SmartFacadeState({
    this.themeMode = ThemeMode.light,
    this.language = AppLanguage.english,
    this.operatingMode = OperatingMode.automatic,
    this.louverAngle = 45,
    this.temperatureCelsius = 26,
    this.deviceIp = '192.168.4.1',
    this.isConnected = true,
    this.isReconnecting = false,
    this.lastError,
    this.isAuthenticated = false,
    this.userName = 'Alex Morgan',
    this.userEmail = 'name@example.com',
  });

  final ThemeMode themeMode;
  final AppLanguage language;
  final OperatingMode operatingMode;
  final double louverAngle;
  final int temperatureCelsius;
  final String deviceIp;
  final bool isConnected;
  final bool isReconnecting;
  final String? lastError;
  final bool isAuthenticated;
  final String userName;
  final String userEmail;

  bool get isDark => themeMode == ThemeMode.dark;
  bool get isAutomatic => operatingMode == OperatingMode.automatic;

  SmartFacadeState copyWith({
    ThemeMode? themeMode,
    AppLanguage? language,
    OperatingMode? operatingMode,
    double? louverAngle,
    int? temperatureCelsius,
    String? deviceIp,
    bool? isConnected,
    bool? isReconnecting,
    String? lastError,
    bool clearError = false,
    bool? isAuthenticated,
    String? userName,
    String? userEmail,
  }) {
    return SmartFacadeState(
      themeMode: themeMode ?? this.themeMode,
      language: language ?? this.language,
      operatingMode: operatingMode ?? this.operatingMode,
      louverAngle: louverAngle ?? this.louverAngle,
      temperatureCelsius: temperatureCelsius ?? this.temperatureCelsius,
      deviceIp: deviceIp ?? this.deviceIp,
      isConnected: isConnected ?? this.isConnected,
      isReconnecting: isReconnecting ?? this.isReconnecting,
      lastError: clearError ? null : (lastError ?? this.lastError),
      isAuthenticated: isAuthenticated ?? this.isAuthenticated,
      userName: userName ?? this.userName,
      userEmail: userEmail ?? this.userEmail,
    );
  }
}

final nodeMcuServiceProvider = Provider<NodeMcuService>((ref) {
  final service = NodeMcuService();
  ref.onDispose(service.dispose);
  return service;
});

class SmartFacadeNotifier extends StateNotifier<SmartFacadeState> {
  SmartFacadeNotifier(this._nodeMcu) : super(const SmartFacadeState());

  final NodeMcuService _nodeMcu;
  Timer? _pollTimer;
  bool _isDraggingSlider = false;

  void setThemeMode(ThemeMode mode) {
    state = state.copyWith(themeMode: mode);
  }

  void setLanguage(AppLanguage language) {
    state = state.copyWith(language: language);
  }

  void startPolling() {
    if (_pollTimer != null) return;
    unawaited(refreshStatus());
    _pollTimer = Timer.periodic(
      const Duration(seconds: 5),
      (_) {
        if (!_isDraggingSlider) {
          unawaited(refreshStatus());
        }
      },
    );
  }

  void stopPolling() {
    _pollTimer?.cancel();
    _pollTimer = null;
  }

  Future<bool> refreshStatus() async {
    try {
      final status = await _nodeMcu.fetchStatus(state.deviceIp);
      if (!mounted) return false;
      state = state.copyWith(
        louverAngle: _isDraggingSlider ? state.louverAngle : status.angle,
        temperatureCelsius: status.temperatureCelsius,
        operatingMode: status.mode,
        isConnected: true,
        clearError: true,
      );
      return true;
    } on NodeMcuException catch (error) {
      if (!mounted) return false;
      state = state.copyWith(
        isConnected: false,
        lastError: error.message,
      );
      return false;
    }
  }

  Future<bool> updateDeviceIp(String newIp) async {
    final sanitized = newIp.trim();
    if (sanitized.isEmpty) return false;
    state = state.copyWith(deviceIp: sanitized, clearError: true);
    return reconnectDevice();
  }

  Future<void> setOperatingMode(OperatingMode mode) async {
    state = state.copyWith(operatingMode: mode);
    try {
      final updated = await _nodeMcu.sendControl(
        deviceIp: state.deviceIp,
        mode: mode,
        angle: state.louverAngle,
      );
      if (!mounted) return;
      state = state.copyWith(
        isConnected: true,
        clearError: true,
        louverAngle: updated?.angle ?? state.louverAngle,
        temperatureCelsius:
            updated?.temperatureCelsius ?? state.temperatureCelsius,
      );
    } on NodeMcuException catch (error) {
      if (!mounted) return;
      state = state.copyWith(isConnected: false, lastError: error.message);
    }
  }

  void setLouverAnglePreview(double angle) {
    _isDraggingSlider = true;
    final clamped = angle.clamp(0.0, 90.0);
    state = state.copyWith(louverAngle: clamped);
  }

  Future<void> commitLouverAngle(double angle) async {
    _isDraggingSlider = false;
    final clamped = angle.clamp(0.0, 90.0);
    state = state.copyWith(louverAngle: clamped);
    try {
      final updated = await _nodeMcu.sendControl(
        deviceIp: state.deviceIp,
        mode: state.operatingMode,
        angle: clamped,
      );
      if (!mounted) return;
      state = state.copyWith(
        isConnected: true,
        clearError: true,
        louverAngle: updated?.angle ?? clamped,
        temperatureCelsius:
            updated?.temperatureCelsius ?? state.temperatureCelsius,
      );
    } on NodeMcuException catch (error) {
      if (!mounted) return;
      state = state.copyWith(isConnected: false, lastError: error.message);
    }
  }

  Future<bool> reconnectDevice() async {
    if (state.isReconnecting) return state.isConnected;
    state = state.copyWith(isReconnecting: true, clearError: true);
    final ok = await refreshStatus();
    if (!mounted) return ok;
    state = state.copyWith(isReconnecting: false);
    return ok;
  }

  void signUp({required String fullName, required String email}) {
    state = state.copyWith(
      isAuthenticated: true,
      userName: fullName.trim().isEmpty ? 'Alex Morgan' : fullName.trim(),
      userEmail: email.trim().isEmpty ? 'name@example.com' : email.trim(),
    );
  }

  void logIn({required String email}) {
    state = state.copyWith(
      isAuthenticated: true,
      userEmail: email.trim().isEmpty ? 'name@example.com' : email.trim(),
    );
  }

  void logOut() {
    stopPolling();
    state = state.copyWith(isAuthenticated: false);
  }

  @override
  void dispose() {
    stopPolling();
    super.dispose();
  }
}

final smartFacadeProvider =
    StateNotifierProvider<SmartFacadeNotifier, SmartFacadeState>(
      (ref) => SmartFacadeNotifier(ref.watch(nodeMcuServiceProvider)),
    );
