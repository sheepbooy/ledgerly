import 'dart:async';

enum VoiceInputState {
  idle,
  listening,
  processing,
  error,
}

class VoiceInputResult {
  final String text;
  final double confidence;

  const VoiceInputResult({required this.text, required this.confidence});
}

class VoiceInputService {
  VoiceInputState _state = VoiceInputState.idle;
  final _stateController = StreamController<VoiceInputState>.broadcast();
  final _resultController = StreamController<VoiceInputResult>.broadcast();
  bool _isAvailable = false;

  VoiceInputState get state => _state;
  Stream<VoiceInputState> get stateStream => _stateController.stream;
  Stream<VoiceInputResult> get results => _resultController.stream;
  bool get isAvailable => _isAvailable;

  Future<bool> initialize() async {
    // In real implementation, would initialize speech_to_text
    _isAvailable = true;
    return _isAvailable;
  }

  Future<void> startListening({String localeId = 'zh_CN'}) async {
    if (!_isAvailable) {
      _setState(VoiceInputState.error);
      return;
    }
    _setState(VoiceInputState.listening);
  }

  Future<void> stopListening() async {
    if (_state == VoiceInputState.listening) {
      _setState(VoiceInputState.processing);
      // In real implementation, finalization happens via speech_to_text callbacks
      _setState(VoiceInputState.idle);
    }
  }

  void cancelListening() {
    _setState(VoiceInputState.idle);
  }

  void handleResult(String text, double confidence) {
    _resultController.add(VoiceInputResult(text: text, confidence: confidence));
    _setState(VoiceInputState.idle);
  }

  void _setState(VoiceInputState newState) {
    _state = newState;
    _stateController.add(newState);
  }

  void dispose() {
    _stateController.close();
    _resultController.close();
  }
}
