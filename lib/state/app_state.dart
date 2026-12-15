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
    this.humidityPercent,
    this.lightIntensity,
    this.calculatedAngle,
    this.actualServoPosition,
    this.movementStatus = 'idle',
    this.deviceIp = '127.0.0.1:8000',
    this.isConnected = true,
    this.mqttConnected = false,
    this.deviceAvailable = false,
    this.deviceStatus = 'waiting',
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
  final double? temperatureCelsius;
  final double? humidityPercent;
  final int? lightIntensity;
  final int? calculatedAngle;
  final int? actualServoPosition;
  final String movementStatus;
  final String deviceIp;
  final bool isConnected;
  final bool mqttConnected;
  final bool deviceAvailable;
  final String deviceStatus;
  final bool isReconnecting;
  final String? lastError;
  final bool isAuthenticated;
  final String userName;
  final String userEmail;

  bool get isDark => themeMode == ThemeMode.dark;
  bool get isAutomatic => operatingMode == OperatingMode.automatic;

  String get formattedTemperature {
    final value = temperatureCelsius;
    if (value == null) return '--';
    return value == value.roundToDouble()
        ? '${value.round()}°C'
        : '${value.toStringAsFixed(1)}°C';
  }

  String get formattedHumidity {
    final value = humidityPercent;
    if (value == null) return '--';
    return value == value.roundToDouble()
        ? '${value.round()}%'
        : '${value.toStringAsFixed(1)}%';
  }

  SmartFacadeState copyWith({
    ThemeMode? themeMode,
    AppLanguage? language,
    OperatingMode? operatingMode,
    double? louverAngle,
    double? temperatureCelsius,
    bool clearTemperature = false,
    double? humidityPercent,
    bool clearHumidity = false,
    int? lightIntensity,
    bool clearLight = false,
    int? calculatedAngle,
    int? actualServoPosition,
    String? movementStatus,
    String? deviceIp,
    bool? isConnected,
    bool? mqttConnected,
    bool? deviceAvailable,
    String? deviceStatus,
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
      temperatureCelsius: clearTemperature
          ? null
          : (temperatureCelsius ?? this.temperatureCelsius),
      humidityPercent: clearHumidity
          ? null
          : (humidityPercent ?? this.humidityPercent),
      lightIntensity: clearLight
          ? null
          : (lightIntensity ?? this.lightIntensity),
      calculatedAngle: calculatedAngle ?? this.calculatedAngle,
      actualServoPosition: actualServoPosition ?? this.actualServoPosition,
      movementStatus: movementStatus ?? this.movementStatus,
      deviceIp: deviceIp ?? this.deviceIp,
      isConnected: isConnected ?? this.isConnected,
      mqttConnected: mqttConnected ?? this.mqttConnected,
      deviceAvailable: deviceAvailable ?? this.deviceAvailable,
      deviceStatus: deviceStatus ?? this.deviceStatus,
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

  void _applyRemoteStatus(NodeMcuStatus status, {bool preserveSlider = false}) {
    state = state.copyWith(
      louverAngle: preserveSlider ? state.louverAngle : status.angle,
      temperatureCelsius: status.temperatureCelsius,
      clearTemperature: status.temperatureCelsius == null,
      humidityPercent: status.humidityPercent,
      clearHumidity: status.humidityPercent == null,
      lightIntensity: status.lightIntensity,
      clearLight: status.lightIntensity == null,
      calculatedAngle: status.calculatedAngle,
      actualServoPosition: status.actualServoPosition,
      movementStatus: status.movementStatus ?? state.movementStatus,
      operatingMode: status.mode,
      mqttConnected: status.mqttConnected ?? state.mqttConnected,
      deviceAvailable: status.deviceAvailable ?? state.deviceAvailable,
      deviceStatus: status.deviceStatus ?? state.deviceStatus,
      isConnected: true,
      clearError: true,
    );
  }

  Future<bool> refreshStatus() async {
    try {
      final status = await _nodeMcu.fetchStatus(state.deviceIp);
      if (!mounted) return false;
      _applyRemoteStatus(status, preserveSlider: _isDraggingSlider);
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
      if (updated != null) {
        _applyRemoteStatus(updated);
      } else {
        state = state.copyWith(isConnected: true, clearError: true);
      }
    } on NodeMcuException catch (error) {
      if (!mounted) return;
      state = state.copyWith(isConnected: false, lastError: error.message);
    }
  }

  void setLouverAnglePreview(double angle) {
    _isDraggingSlider = true;
    final clamped = angle.clamp(0.0, 180.0);
    state = state.copyWith(louverAngle: clamped);
  }

  Future<void> commitLouverAngle(double angle) async {
    _isDraggingSlider = false;
    final clamped = angle.clamp(0.0, 180.0);
    state = state.copyWith(louverAngle: clamped);
    try {
      final updated = await _nodeMcu.sendControl(
        deviceIp: state.deviceIp,
        mode: state.operatingMode,
        angle: clamped,
      );
      if (!mounted) return;
      if (updated != null) {
        _applyRemoteStatus(updated);
      } else {
        state = state.copyWith(isConnected: true, clearError: true);
      }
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
