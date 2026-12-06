import 'dart:async';

import 'package:phone_state/phone_state.dart';

import '../domain/models/call_event.dart' as domain;

/// Listens to Android phone state changes and emits normalized [domain.CallEvent]s.
/// Handles call waiting / multiple simultaneous calls by tracking active call state.
class CallDetectionService {
  StreamSubscription<PhoneState>? _subscription;
  final StreamController<domain.CallEvent> _controller =
      StreamController<domain.CallEvent>.broadcast();

  bool _isCallActive = false;
  String? _activeNumber;

  Stream<domain.CallEvent> get callEvents => _controller.stream;
  bool get isCallActive => _isCallActive;

  void startListening() {
    _subscription?.cancel();
    _subscription = PhoneState.stream.listen((PhoneState event) {
      final number = event.number;
      switch (event.status) {
        case PhoneStateStatus.CALL_INCOMING:
          if (!_isCallActive) {
            _activeNumber = number;
            _controller.add(
              domain.CallEvent(
                state: domain.CallState.ringing,
                phoneNumber: number,
                timestamp: DateTime.now(),
              ),
            );
          }
          break;

        case PhoneStateStatus.CALL_STARTED:
          // Guard against duplicate OFFHOOK events (e.g., call waiting).
          if (!_isCallActive) {
            _isCallActive = true;
            _activeNumber = (number != null && number.isNotEmpty)
                ? number
                : _activeNumber;
            _controller.add(
              domain.CallEvent(
                state: domain.CallState.offhook,
                phoneNumber: _activeNumber,
                timestamp: DateTime.now(),
              ),
            );
          }
          break;

        case PhoneStateStatus.CALL_ENDED:
          if (_isCallActive) {
            _isCallActive = false;
            final endedNumber = _activeNumber;
            _activeNumber = null;
            _controller.add(
              domain.CallEvent(
                state: domain.CallState.idle,
                phoneNumber: endedNumber,
                timestamp: DateTime.now(),
              ),
            );
          }
          break;

        case PhoneStateStatus.NOTHING:
          break;
      }
    });
  }

  void stopListening() {
    _subscription?.cancel();
    _subscription = null;
  }

  void dispose() {
    stopListening();
    _controller.close();
  }
}

