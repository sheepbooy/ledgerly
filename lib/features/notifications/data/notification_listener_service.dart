import 'dart:async';

import 'notification_parser.dart';

class NotificationEvent {
  final String packageName;
  final String title;
  final String text;
  final DateTime timestamp;

  const NotificationEvent({
    required this.packageName,
    required this.title,
    required this.text,
    required this.timestamp,
  });
}

class NotificationListenerService {
  final NotificationParser _parser;
  final _controller = StreamController<ParsedNotification>.broadcast();
  final Set<String> _monitoredPackages = {};
  bool _isListening = false;

  NotificationListenerService(this._parser);

  Stream<ParsedNotification> get notifications => _controller.stream;
  bool get isListening => _isListening;
  Set<String> get monitoredPackages => Set.unmodifiable(_monitoredPackages);

  void addMonitoredPackage(String packageName) {
    _monitoredPackages.add(packageName);
  }

  void removeMonitoredPackage(String packageName) {
    _monitoredPackages.remove(packageName);
  }

  void setMonitoredPackages(Set<String> packages) {
    _monitoredPackages
      ..clear()
      ..addAll(packages);
  }

  Future<bool> requestPermission() async {
    // Platform-specific implementation would go here
    // For now, returns true to indicate permission would be requested
    return true;
  }

  Future<bool> checkPermission() async {
    // Platform-specific implementation would go here
    return _isListening;
  }

  void startListening() {
    _isListening = true;
  }

  void stopListening() {
    _isListening = false;
  }

  void handleNotification(NotificationEvent event) {
    if (!_isListening) return;
    if (_monitoredPackages.isNotEmpty &&
        !_monitoredPackages.contains(event.packageName)) {
      return;
    }

    final parsed = _parser.parse(event.text, event.packageName);
    if (parsed.isValid) {
      _controller.add(parsed);
    }
  }

  void dispose() {
    _controller.close();
    _isListening = false;
  }
}
