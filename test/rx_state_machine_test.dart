import 'package:flutter_test/flutter_test.dart';
import 'package:rx_state_machine/rx_state_machine.dart';

abstract class State {}

class Open extends State {}

class Closed extends State {}

class Locked extends State {}

abstract class Event {}

class OnOpening extends Event {}

class OnClosing extends Event {}

class OnLocking extends Event {}

enum SideEffect { logClosed }

void main() {
  late List<String> calls;
  late List<Transition<State, Event, SideEffect>> transitions;

  RxStateMachine<State, Event, SideEffect> createMachine({State? initialState}) =>
      RxStateMachine<State, Event, SideEffect>.create((g) => g
        ..initialState(initialState ?? Open())
        ..finishStates({Locked()})
        ..state<Open>((b) => b
          ..on<OnClosing>((state, event) => b.transitionTo(Closed(), SideEffect.logClosed))
          ..onExit((state, cause) => calls.add('exit Open by ${cause.runtimeType}')))
        ..state<Closed>((b) => b
          ..on<OnOpening>((state, event) => b.transitionTo(Open()))
          ..on<OnLocking>((state, event) => b.transitionTo(Locked()))
          ..onEnter((state, cause) => calls.add('enter Closed by ${cause.runtimeType}'))
          ..onExit((state, cause) => calls.add('exit Closed by ${cause.runtimeType}')))
        ..onTransition(transitions.add));

  setUp(() {
    calls = [];
    transitions = [];
  });

  group('initial state', () {
    test('starts in the initial state', () {
      expect(createMachine().state, isA<Open>());
    });

    test('throws a StateError when no initial state is set', () {
      expect(
        () => RxStateMachine<State, Event, SideEffect>.create((g) => g..state<Open>((b) {})),
        throwsStateError,
      );
    });

    test('as() creates a machine with the same graph but another initial state', () {
      final machine = createMachine().as((g) => g.initialState(Closed()));

      expect(machine.state, isA<Closed>());
      expect(machine.transition(OnOpening()), isA<Valid>());
      expect(machine.state, isA<Open>());
    });
  });

  group('valid transition', () {
    test('moves to the target state and carries the side effect', () {
      final machine = createMachine();
      final from = machine.state;
      final event = OnClosing();

      final transition = machine.transition(event);

      expect(transition, isA<Valid<State, Event, SideEffect>>());
      final valid = transition as Valid<State, Event, SideEffect>;
      expect(valid.fromState, same(from));
      expect(valid.event, same(event));
      expect(valid.toState, isA<Closed>());
      expect(valid.sideEffect, SideEffect.logClosed);
      expect(machine.state, isA<Closed>());
    });

    test('has no side effect when none is declared', () {
      final machine = createMachine(initialState: Closed());

      final transition = machine.transition(OnOpening()) as Valid<State, Event, SideEffect>;

      expect(transition.sideEffect, isNull);
    });

    test('calls onExit of the old state before onEnter of the new state', () {
      final machine = createMachine();

      machine.transition(OnClosing());
      machine.transition(OnOpening());

      expect(calls, [
        'exit Open by OnClosing',
        'enter Closed by OnClosing',
        'exit Closed by OnOpening',
      ]);
    });
  });

  group('invalid transition', () {
    test('keeps the current state when the event is not handled', () {
      final machine = createMachine();
      final from = machine.state;
      final event = OnOpening();

      final transition = machine.transition(event);

      expect(transition, isA<Invalid<State, Event, SideEffect>>());
      final invalid = transition as Invalid<State, Event, SideEffect>;
      expect(invalid.fromState, same(from));
      expect(invalid.event, same(event));
      expect(machine.state, same(from));
    });

    test('does not call onEnter or onExit', () {
      createMachine().transition(OnOpening());

      expect(calls, isEmpty);
    });
  });

  group('listeners', () {
    test('onTransition is called for valid and invalid transitions', () {
      final machine = createMachine();

      final first = machine.transition(OnOpening());
      final second = machine.transition(OnClosing());

      expect(transitions, [same(first), same(second)]);
      expect(transitions.first, isA<Invalid>());
      expect(transitions.last, isA<Valid>());
    });

    test('states emits the current state and every state change', () async {
      final machine = createMachine();

      final expectation = expectLater(
        machine.states,
        emitsInOrder([isA<Open>(), isA<Closed>(), isA<Locked>()]),
      );

      machine.transition(OnClosing());
      machine.transition(OnClosing()); // invalid: emits nothing
      machine.transition(OnLocking());

      await expectation;
    });
  });

  group('graph builder', () {
    test('build() collects initial state, finish states and definitions', () {
      final finish = {Locked()};
      final graph = (GraphBuilder<State, Event, SideEffect>()
            ..initialState(Open())
            ..finishStates(finish)
            ..state<Open>((b) {}))
          .build();

      expect(graph.initialState, isA<Open>());
      expect(graph.finishStates, same(finish));
      expect(graph.stateDefinitions.keys, [Open]);
      expect(graph.onTransitionListeners, isEmpty);
    });
  });
}
