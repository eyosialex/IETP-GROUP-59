import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

enum OperatingMode { automatic, manual }

class NodeMcuStatus {
  const NodeMcuStatus({
    required this.angle,
    required this.temperatureCelsius,
    required this.mode,
    this.humidityPercent,
    this.lightIntensity,
    this.calculatedAngle,
    this.actualServoPosition,
    this.movementStatus,
    this.mqttConnected,
    this.deviceAvailable,
    this.deviceStatus,
  });

  final double angle;
  final double? temperatureCelsius;
  final OperatingMode mode;
  final double? humidityPercent;
  final int? lightIntensity;
  final int? calculatedAngle;
  final int? actualServoPosition;
  final String? movementStatus;
  final bool? mqttConnected;
  final bool? deviceAvailable;
  final String? deviceStatus;

  factory NodeMcuStatus.fromJson(Map<String, dynamic> json) {
    final rawAngle = (json['angle'] as num?)?.toDouble() ?? 0.0;
    final rawTemp = (json['temperature'] as num? ?? json['temp'] as num?)?.toDouble();
    final rawHumidity = (json['humidity'] as num?)?.toDouble();
    final rawLight = (json['light'] as num?)?.round();
    final rawCalcAngle = (json['calculated_angle'] as num?)?.round();
    final rawActualPos = (json['actual_servo_position'] as num?)?.round();
    final rawMode = (json['mode'] as String? ?? 'automatic').toLowerCase();

    return NodeMcuStatus(
      angle: rawAngle.clamp(0.0, 180.0),
      temperatureCelsius: rawTemp,
      mode: rawMode.startsWith('man')
          ? OperatingMode.manual
          : OperatingMode.automatic,
      humidityPercent: rawHumidity,
      lightIntensity: rawLight,
      calculatedAngle: rawCalcAngle,
      actualServoPosition: rawActualPos,
      movementStatus: json['movement_status'] as String?,
      mqttConnected: json['mqtt_connected'] as bool?,
      deviceAvailable: json['device_available'] as bool?,
      deviceStatus: json['device_status'] as String?,
    );
  }
}

class NodeMcuException implements Exception {
  const NodeMcuException(this.message);
  final String message;

  @override
  String toString() => message;
}

/// HTTP REST client for communicating with the Smart Facade FastAPI backend (or NodeMCU).
///
/// Expected endpoints:
/// - `GET /status` -> `{"angle": 88, "temperature": 28.5, "humidity": 60, "light": 1500, "mode": "automatic", ...}`
/// - `POST /control` -> `{"mode": "manual", "angle": 45}`
class NodeMcuService {
  NodeMcuService({
    http.Client? client,
    this.timeout = const Duration(seconds: 5),
  }) : _client = client ?? http.Client();

  final http.Client _client;
  final Duration timeout;

  static Uri buildEndpoint(String hostOrIp, String path) {
    final trimmed = hostOrIp.trim();
    final withScheme =
        trimmed.startsWith('http://') || trimmed.startsWith('https://')
            ? trimmed
            : 'http://$trimmed';
    final base = Uri.parse(withScheme);
    return base.replace(path: path);
  }

  Future<NodeMcuStatus> fetchStatus(String deviceIp) async {
    final uri = buildEndpoint(deviceIp, '/status');
    try {
      final response = await _client.get(uri).timeout(timeout);
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw NodeMcuException(
          'Device returned HTTP ${response.statusCode}',
        );
      }
      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) {
        throw const NodeMcuException('Invalid JSON payload from NodeMCU');
      }
      return NodeMcuStatus.fromJson(decoded);
    } on TimeoutException {
      throw NodeMcuException('Connection timed out reaching $deviceIp');
    } on FormatException {
      throw const NodeMcuException('Malformed status JSON from NodeMCU');
    } catch (error) {
      if (error is NodeMcuException) rethrow;
      throw NodeMcuException('Unable to reach $deviceIp');
    }
  }

  Future<NodeMcuStatus?> sendControl({
    required String deviceIp,
    required OperatingMode mode,
    required double angle,
  }) async {
    final uri = buildEndpoint(deviceIp, '/control');
    final body = jsonEncode({
      'mode': mode == OperatingMode.manual ? 'manual' : 'automatic',
      'angle': angle.round().clamp(0, 180),
    });

    try {
      final response = await _client
          .post(
            uri,
            headers: const {'Content-Type': 'application/json'},
            body: body,
          )
          .timeout(timeout);

      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw NodeMcuException(
          'Control request failed (HTTP ${response.statusCode})',
        );
      }
      if (response.body.trim().isEmpty) return null;
      final decoded = jsonDecode(response.body);
      if (decoded is Map<String, dynamic>) {
        return NodeMcuStatus.fromJson(decoded);
      }
      return null;
    } on TimeoutException {
      throw NodeMcuException('Control timed out reaching $deviceIp');
    } on FormatException {
      return null;
    } catch (error) {
      if (error is NodeMcuException) rethrow;
      throw NodeMcuException('Unable to reach $deviceIp');
    }
  }

  void dispose() {
    _client.close();
  }
}
