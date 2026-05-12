import 'package:flutter_test/flutter_test.dart';
import 'package:ledgerly/features/notifications/data/notification_listener_service.dart';
import 'package:ledgerly/features/notifications/data/notification_parser.dart';

void main() {
  late NotificationListenerService service;
  late NotificationParser parser;

  setUp(() {
    parser = NotificationParser();
    service = NotificationListenerService(parser);
  });

  tearDown(() {
    service.dispose();
  });

  group('NotificationListenerService', () {
    test('should start in non-listening state', () {
      expect(service.isListening, false);
    });

    test('should start listening', () {
      service.startListening();
      expect(service.isListening, true);
    });

    test('should stop listening', () {
      service.startListening();
      service.stopListening();
      expect(service.isListening, false);
    });

    test('should manage monitored packages', () {
      service.addMonitoredPackage('com.alipay');
      service.addMonitoredPackage('com.tencent.mm');

      expect(service.monitoredPackages, contains('com.alipay'));
      expect(service.monitoredPackages, contains('com.tencent.mm'));

      service.removeMonitoredPackage('com.alipay');
      expect(service.monitoredPackages, isNot(contains('com.alipay')));
    });

    test('should set monitored packages in batch', () {
      service.setMonitoredPackages({'pkg1', 'pkg2', 'pkg3'});
      expect(service.monitoredPackages, hasLength(3));

      service.setMonitoredPackages({'pkg4'});
      expect(service.monitoredPackages, hasLength(1));
      expect(service.monitoredPackages, contains('pkg4'));
    });

    test('should emit parsed notification when listening', () async {
      service.startListening();

      final future = service.notifications.first;

      service.handleNotification(NotificationEvent(
        packageName: 'com.eg.android.AlipayGphone',
        title: '支付宝',
        text: '你已成功付款25.00元',
        timestamp: DateTime.now(),
      ));

      final result = await future;
      expect(result.isValid, true);
      expect(result.amount, 25.0);
    });

    test('should not emit when not listening', () async {
      final results = <dynamic>[];
      service.notifications.listen((n) => results.add(n));

      service.handleNotification(NotificationEvent(
        packageName: 'com.eg.android.AlipayGphone',
        title: '支付宝',
        text: '你已成功付款25.00元',
        timestamp: DateTime.now(),
      ));

      await Future.delayed(const Duration(milliseconds: 50));
      expect(results, isEmpty);
    });

    test('should filter by monitored packages', () async {
      service.startListening();
      service.setMonitoredPackages({'com.tencent.mm'});

      final results = <dynamic>[];
      service.notifications.listen((n) => results.add(n));

      service.handleNotification(NotificationEvent(
        packageName: 'com.eg.android.AlipayGphone',
        title: '支付宝',
        text: '你已成功付款25.00元',
        timestamp: DateTime.now(),
      ));

      await Future.delayed(const Duration(milliseconds: 50));
      expect(results, isEmpty);
    });

    test('should not emit invalid notifications', () async {
      service.startListening();

      final results = <dynamic>[];
      service.notifications.listen((n) => results.add(n));

      service.handleNotification(NotificationEvent(
        packageName: 'com.eg.android.AlipayGphone',
        title: '支付宝',
        text: '您的芝麻信用已更新',
        timestamp: DateTime.now(),
      ));

      await Future.delayed(const Duration(milliseconds: 50));
      expect(results, isEmpty);
    });
  });
}
