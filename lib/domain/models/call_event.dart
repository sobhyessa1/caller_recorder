/// Normalized phone call states.
enum CallState {
  idle,
  ringing,
  offhook,
}

/// Represents a phone call state transition event.
class CallEvent {
  const CallEvent({
    required this.state,
    this.phoneNumber,
    required this.timestamp,
  });

  final CallState state;
  final String? phoneNumber;
  final DateTime timestamp;
}

