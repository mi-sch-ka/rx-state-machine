part of 'rx_state_machine.dart';

/// The result of feeding an event into an [RxStateMachine].
///
/// A transition is either [Valid], when the current state defines a
/// transition for the event, or [Invalid] otherwise.
abstract class Transition<STATE, EVENT, SIDE_EFFECT> {
  Transition._();

  /// Creates a [Valid] transition from [fromState] to [toState],
  /// triggered by [event] and carrying an optional [sideEffect].
  factory Transition.valid(STATE fromState, EVENT event, STATE toState, SIDE_EFFECT? sideEffect) =>
      Valid(fromState, event, toState, sideEffect);

  /// Creates an [Invalid] transition for an [event] that [state] does not
  /// handle.
  factory Transition.invalid(STATE state, EVENT event) => Invalid(state, event);
}

/// A transition that moved the state machine into a new state.
class Valid<STATE, EVENT, SIDE_EFFECT> extends Transition<STATE, EVENT, SIDE_EFFECT> {
  /// Creates a valid transition from [fromState] to [toState].
  Valid(this.fromState, this.event, this.toState, this.sideEffect) : super._();

  /// The state the machine was in before the transition.
  final STATE fromState;

  /// The event that triggered the transition.
  final EVENT event;

  /// The state the machine is in after the transition.
  final STATE toState;

  /// The optional side effect declared for this transition.
  final SIDE_EFFECT? sideEffect;
}

/// A transition that was rejected because the current state does not handle
/// the event. The state machine stays in [fromState].
class Invalid<STATE, EVENT, SIDE_EFFECT> extends Transition<STATE, EVENT, SIDE_EFFECT> {
  /// Creates an invalid transition for [event] in [fromState].
  Invalid(this.fromState, this.event) : super._();

  /// The state the machine was (and still is) in.
  final STATE fromState;

  /// The event that could not be handled.
  final EVENT event;
}
