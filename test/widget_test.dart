import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import 'package:smart_facade/main.dart';
import 'package:smart_facade/services/node_mcu_service.dart';
import 'package:smart_facade/state/app_state.dart';

void main() {
  Widget buildApp({
    String initialLocation = '/welcome',
    NodeMcuService? service,
  }) {
    final mockService = service ??
        NodeMcuService(
          client: MockClient((request) async {
            if (request.url.path == '/status') {
              return http.Response(
                jsonEncode({
                  'angle': 45,
                  'temperature': 26,
                  'mode': 'automatic',
                }),
                200,
              );
            }
            if (request.url.path == '/control') {
              return http.Response(request.body, 200);
            }
            return http.Response('Not found', 404);
          }),
        );

    return ProviderScope(
      overrides: [
        nodeMcuServiceProvider.overrideWithValue(mockService),
      ],
      child: SmartFacadeApp(initialLocation: initialLocation),
    );
  }

  testWidgets('Welcome -> Sign Up -> Log In -> Home Dashboard flow', (
    tester,
  ) async {
    await tester.pumpWidget(buildApp());
    await tester.pumpAndSettle();

    expect(find.text('Intelligent Shading.\nSmarter Living.'), findsOneWidget);
    expect(find.text('Get Started'), findsOneWidget);

    await tester.tap(find.text('Get Started'));
    await tester.pumpAndSettle();

    expect(find.text('Create Account'), findsOneWidget);
    await tester.ensureVisible(find.text('Log In'));
    await tester.tap(find.text('Log In'));
    await tester.pumpAndSettle();

    expect(find.text('Welcome Back'), findsOneWidget);

    await tester.enterText(
      find.byType(TextFormField).at(0),
      'alex@smartfacade.io',
    );
    await tester.enterText(find.byType(TextFormField).at(1), 'secret123');
    await tester.tap(find.text('Log In'));
    await tester.pumpAndSettle();

    expect(find.text('Welcome!'), findsOneWidget);
    expect(find.text('45°'), findsOneWidget);
    expect(find.text('26°C'), findsOneWidget);
    expect(find.text('Connected'), findsOneWidget);
  });

  testWidgets('Window Control sends mode and angle over Wi-Fi HTTP API', (
    tester,
  ) async {
    final recordedRequests = <String>[];
    final service = NodeMcuService(
      client: MockClient((request) async {
        recordedRequests.add('${request.method} ${request.url} ${request.body}');
        if (request.url.path == '/status') {
          return http.Response(
            jsonEncode({
              'angle': 30,
              'temperature': 24,
              'mode': 'automatic',
            }),
            200,
          );
        }
        if (request.url.path == '/control') {
          return http.Response(request.body, 200);
        }
        return http.Response('Not found', 404);
      }),
    );

    await tester.pumpWidget(buildApp(initialLocation: '/home', service: service));
    await tester.pumpAndSettle();

    expect(find.text('30°'), findsOneWidget);
    expect(find.text('24°C'), findsOneWidget);

    await tester.tap(find.text('Control'));
    await tester.pumpAndSettle();

    expect(find.text('Window Control'), findsOneWidget);
    expect(find.text('Automatic Active'), findsOneWidget);
    expect(find.text('Auto Locked'), findsOneWidget);
    expect(find.byType(Slider), findsNothing);

    await tester.tap(find.text('Manual'));
    await tester.pumpAndSettle();

    expect(find.text('Manual Active'), findsNWidgets(2));
    expect(find.byType(Slider), findsOneWidget);
    expect(
      recordedRequests.any(
        (entry) =>
            entry.contains('POST http://127.0.0.1:8000/control') &&
            entry.contains('"mode":"manual"'),
      ),
      isTrue,
    );
  });

  testWidgets('Home Dashboard and Control support FastAPI 0-180 angle, humidity, and light', (
    tester,
  ) async {
    final controlPayloads = <String>[];
    final service = NodeMcuService(
      client: MockClient((request) async {
        if (request.url.path == '/status') {
          return http.Response(
            jsonEncode({
              'angle': 135,
              'calculated_angle': 88,
              'actual_servo_position': 135,
              'movement_status': 'positioned',
              'temperature': 28.5,
              'humidity': 60.0,
              'light': 1500,
              'mode': 'automatic',
              'mqtt_connected': true,
              'device_available': true,
              'device_status': 'online',
            }),
            200,
          );
        }
        if (request.url.path == '/control') {
          controlPayloads.add(request.body);
          return http.Response(request.body, 200);
        }
        return http.Response('Not found', 404);
      }),
    );

    await tester.pumpWidget(buildApp(initialLocation: '/home', service: service));
    await tester.pumpAndSettle();

    expect(find.text('135°'), findsOneWidget);
    expect(find.text('28.5°C'), findsOneWidget);
    expect(find.text('60%'), findsOneWidget);
    expect(find.text('1500'), findsOneWidget);
    expect(find.text('ESP32: Online'), findsOneWidget);

    await tester.tap(find.text('Control'));
    await tester.pumpAndSettle();

    expect(find.text('TEMPERATURE & LIGHT REGULATION'), findsOneWidget);
    expect(find.text('Positioned'), findsOneWidget);
    expect(find.text('28.5°C'), findsOneWidget);
    expect(find.text('1500'), findsOneWidget);
    expect(find.text('88°'), findsOneWidget);
    expect(find.text('135°'), findsNWidgets(2));

    await tester.tap(find.text('Manual'));
    await tester.pumpAndSettle();

    expect(find.text('180°'), findsOneWidget);
    final slider = tester.widget<Slider>(find.byType(Slider));
    expect(slider.max, 180.0);
    expect(slider.value, 135.0);

    await tester.ensureVisible(find.text('Balanced 90°'));
    await tester.tap(find.text('Balanced 90°'));
    await tester.pumpAndSettle();

    expect(
      controlPayloads.any(
        (body) => body.contains('"mode":"manual"') && body.contains('"angle":90'),
      ),
      isTrue,
    );
  });

  testWidgets('Settings edits NodeMCU IP, switches theme/language, and logs out', (
    tester,
  ) async {
    final requestedHosts = <String>[];
    final service = NodeMcuService(
      client: MockClient((request) async {
        requestedHosts.add(request.url.host);
        return http.Response(
          jsonEncode({
            'angle': 45,
            'temperature': 26,
            'mode': 'automatic',
          }),
          200,
        );
      }),
    );

    await tester.pumpWidget(
      buildApp(initialLocation: '/settings', service: service),
    );
    await tester.pumpAndSettle();

    expect(find.text('Settings'), findsWidgets);
    expect(find.text('Smart Facade Node MCU'), findsOneWidget);

    await tester.tap(find.byTooltip('NodeMCU IP Address'));
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).last, '192.168.1.50');
    await tester.tap(find.text('Save'));
    await tester.pumpAndSettle();

    expect(requestedHosts.contains('192.168.1.50'), isTrue);

    await tester.ensureVisible(find.text('Dark Mode'));
    await tester.tap(find.text('Dark Mode'));
    await tester.pumpAndSettle();
    expect(find.text('Selected: Dark'), findsOneWidget);

    await tester.ensureVisible(find.text('Afaan Oromoo'));
    await tester.tap(find.text('Afaan Oromoo'));
    await tester.pumpAndSettle();
    expect(find.text('Qindaa’ina'), findsWidgets);

    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();

    await tester.ensureVisible(find.text('Log Out'));
    await tester.tap(find.text('Log Out'));
    await tester.pumpAndSettle();

    expect(find.text('Log Out?'), findsOneWidget);
    expect(find.text('Façade automation persists safely'), findsOneWidget);

    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(find.text('Log Out?'), findsNothing);

    await tester.ensureVisible(find.text('Log Out'));
    await tester.tap(find.text('Log Out'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Log Out').last);
    await tester.pumpAndSettle();
    expect(find.text('Welcome Back'), findsOneWidget);
  });

  testWidgets('WelcomeScreen handles zero-height viewport without BoxConstraints error', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(360, 0);
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(buildApp());
    await tester.pump();

    expect(tester.takeException(), isNull);
  });
}
