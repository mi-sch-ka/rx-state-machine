part of 'rx_state_machine.dart';

/// The immutable description of a state machine: its initial state, finish
/// states, state definitions and transition listeners.
///
/// A graph is usually created through a [GraphBuilder].
class Graph<STATE, EVENT, SIDE_EFFECT> {
  /// Creates a graph from its parts.
  Graph(this.initialState, this.finishStates, this.stateDefinitions, this.onTransitionListeners);

  /// The state the machine starts in.
  final STATE initialState;

  /// The states in which the machine is considered finished, if any.
  final Set<STATE>? finishStates;

  /// The definitions of all states, keyed by the state's runtime type.
  final Map<Type, _State<STATE, EVENT, SIDE_EFFECT>> stateDefinitions;

  /// The listeners called on every transition.
  final List<TransitionListener<STATE, EVENT, SIDE_EFFECT>> onTransitionListeners;
}

class _State<STATE, EVENT, SIDE_EFFECT> {
  _State();

  final Map<Type, TransitionTo<STATE, SIDE_EFFECT> Function(STATE, EVENT)> transitions = {};
  final List<Function(STATE, EVENT)> onEnterListeners = [];
  final List<Function(STATE, EVENT)> onExitListeners = [];
}

/// The target of a transition, created with
/// [StateDefinitionBuilder.transitionTo].
class TransitionTo<STATE, SIDE_EFFECT> {
  TransitionTo._(this.toState, [this.sideEffect]);

  /// The state to transition to.
  final STATE toState;

  /// The optional side effect of the transition.
  final SIDE_EFFECT? sideEffect;
}

/// Builds a [Graph] for an [RxStateMachine].
class GraphBuilder<STATE, EVENT, SIDE_EFFECT> {
  /// Creates a builder, optionally pre-filled with an existing [Graph].
  GraphBuilder([this._graph]);

  final Graph<STATE, EVENT, SIDE_EFFECT>? _graph;

  late STATE? _initialState = _graph?.initialState;
  late Set<STATE>? _finishStates = _graph?.finishStates;
  late final Map<Type, _State<STATE, EVENT, SIDE_EFFECT>> _stateDefinitions = _graph?.stateDefinitions ?? {};
  late List<TransitionListener<STATE, EVENT, SIDE_EFFECT>> _onTransitionListeners = _graph?.onTransitionListeners ?? [];

  /// Sets the state the machine starts in. Required.
  void initialState(STATE state) => _initialState = state;

  /// Sets the states in which the machine is considered finished.
  void finishStates(Set<STATE> states) => _finishStates = states;

  /// Adds state definition.
  void state<S extends STATE>(BuildState<S, STATE, EVENT, SIDE_EFFECT> buildState) {
    final builder = StateDefinitionBuilder<S, STATE, EVENT, SIDE_EFFECT>();
    buildState(builder);
    final definition = builder.build();
    _stateDefinitions[S] = definition;
  }

  /// Sets [listener] that will be called on each transition.
  void onTransition(TransitionListener<STATE, EVENT, SIDE_EFFECT> listener) => _onTransitionListeners.add(listener);

  /// Builds the [Graph].
  ///
  /// Throws a [StateError] if no initial state was set.
  Graph<STATE, EVENT, SIDE_EFFECT> build() {
    final initialState = _initialState;
    if (initialState == null) {
      throw StateError('initialState must be set before building the graph');
    }
    return Graph(initialState, _finishStates, _stateDefinitions, _onTransitionListeners);
  }
}

/// Defines the transitions and listeners of the state [S].
class StateDefinitionBuilder<S extends STATE, STATE, EVENT, SIDE_EFFECT> {
  final _State<STATE, EVENT, SIDE_EFFECT> _stateDefinition = _State();

  /// Defines how the state reacts to events of type [E].
  ///
  /// [createTransitionTo] typically returns [transitionTo].
  void on<E extends EVENT>(CreateTransitionTo<S, STATE, E, EVENT, SIDE_EFFECT> createTransitionTo) {
    _stateDefinition.transitions[E] = (STATE state, EVENT event) => createTransitionTo(state as S, event as E);
  }

  /// Registers [doOnEnter], called whenever the machine enters this state.
  void onEnter(void Function(S, EVENT) doOnEnter) {
    _stateDefinition.onEnterListeners.add((STATE state, EVENT cause) => doOnEnter.call(state as S, cause));
  }

  /// Registers [doOnExit], called whenever the machine leaves this state.
  void onExit(void Function(S, EVENT) doOnExit) {
    _stateDefinition.onExitListeners.add((STATE state, EVENT cause) => doOnExit.call(state as S, cause));
  }

  /// Creates a transition to [toState] with an optional [sideEffect].
  TransitionTo<STATE, SIDE_EFFECT> transitionTo(
    STATE toState, [
    SIDE_EFFECT? sideEffect,
  ]) =>
      TransitionTo._(toState, sideEffect);

  /// Returns the collected state definition. Used by [GraphBuilder.state].
  _State<STATE, EVENT, SIDE_EFFECT> build() => _stateDefinition;
}

/// Creates the [TransitionTo] for an event of type [E] in state [S].
typedef CreateTransitionTo<S extends STATE, STATE, E extends EVENT, EVENT, SIDE_EFFECT>
    = TransitionTo<STATE, SIDE_EFFECT> Function(S s, E e);

/// Configures a state through a [StateDefinitionBuilder].
typedef BuildState<S extends STATE, STATE, EVENT, SIDE_EFFECT> = Function(
    StateDefinitionBuilder<S, STATE, EVENT, SIDE_EFFECT>);

/// Configures a state machine graph through a [GraphBuilder].
typedef BuildGraph<STATE, EVENT, SIDE_EFFECT> = void Function(GraphBuilder<STATE, EVENT, SIDE_EFFECT>);

/// Called with every [Transition] of a state machine.
typedef TransitionListener<STATE, EVENT, SIDE_EFFECT> = void Function(Transition<STATE, EVENT, SIDE_EFFECT>);

/// A callback that receives a single value of type [T].
typedef VoidCallback<T> = void Function(T);
