import 'package:flutter_test/flutter_test.dart';
import 'package:ledgerly/features/voice/data/voice_input_service.dart';

void main() {
  late VoiceInputService service;

  setUp(() {
    service = VoiceInputService();
  });

  tearDown(() {
    service.dispose();
  });

  group('VoiceInputService', () {
    test('should start in idle state', () {
      expect(service.state, VoiceInputState.idle);
    });

    test('should not be available before initialization', () {
      expect(service.isAvailable, false);
    });

    test('should be available after initialization', () async {
      final result = await service.initialize();
      expect(result, true);
      expect(service.isAvailable, true);
    });

    test('should enter listening state when started', () async {
      await service.initialize();
      await service.startListening();
      expect(service.state, VoiceInputState.listening);
    });

    test('should return to idle after stopping', () async {
      await service.initialize();
      await service.startListening();
      await service.stopListening();
      expect(service.state, VoiceInputState.idle);
    });

    test('should enter error state if not initialized', () async {
      await service.startListening();
      expect(service.state, VoiceInputState.error);
    });

    test('should cancel listening', () async {
      await service.initialize();
      await service.startListening();
      service.cancelListening();
      expect(service.state, VoiceInputState.idle);
    });

    test('should emit state changes', () async {
      await service.initialize();

      final states = <VoiceInputState>[];
      service.stateStream.listen((s) => states.add(s));

      await service.startListening();
      await service.stopListening();

      await Future.delayed(const Duration(milliseconds: 50));

      expect(states, contains(VoiceInputState.listening));
      expect(states.last, VoiceInputState.idle);
    });

    test('should emit results on handleResult', () async {
      await service.initialize();

      final future = service.results.first;
      service.handleResult('记录午饭35元', 0.95);

      final result = await future;
      expect(result.text, '记录午饭35元');
      expect(result.confidence, 0.95);
    });
  });
}
