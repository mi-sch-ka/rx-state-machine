/// A reactive finite state machine for Dart.
///
/// Create a machine with [RxStateMachine.create], describe its states,
/// events and transitions through a [GraphBuilder], then drive it with
/// [RxStateMachine.transition] and observe it via [RxStateMachine.states].
library state_machine;

export 'src/rx_state_machine.dart';
