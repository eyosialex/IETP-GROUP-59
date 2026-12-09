import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

enum OperatingMode { automatic, manual }

class NodeMcuStatus {
  const NodeMcuStatus({
    required this.angle,
    required this.temperatureCelsius,
    required this.mode,
  });

  final double angle;
  final int temperatureCelsius;
  final OperatingMode mode;

  factory NodeMcuStatus.fromJson(Map<String, dynamic> json) {
    final rawAngle = (json['angle'] as num?)?.toDouble() ?? 45.0;
    final rawTemp =
        (json['temperature'] as num? ?? json['temp'] as num?)?.round() ?? 26;
    final rawMode = (json['mode'] as String? ?? 'automatic').toLowerCase();

    return NodeMcuStatus(
      angle: rawAngle.clamp(0.0, 90.0),
      temperatureCelsius: rawTemp,
      mode: rawMode.startsWith('man')
          ? OperatingMode.manual
          : OperatingMode.automatic,
    );
  }
}

class NodeMcuException implements Exception {
  const NodeMcuException(this.message);
  final String message;

  @override
  String toString() => message;
}

/// HTTP REST client for communicating with the Smart Facade NodeMCU over Wi-Fi.
///
/// Expected endpoints on the NodeMCU:
/// - `GET /status` -> `{"angle": 45, "temperature": 26, "mode": "automatic"}`
/// - `POST /control` -> `{"mode": "manual", "angle": 45}`
class NodeMcuService {
  NodeMcuService({
    http.Client? client,
    this.timeout = const Duration(seconds: 3),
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
      'angle': angle.round().clamp(0, 90),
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
