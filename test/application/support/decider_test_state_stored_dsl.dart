import 'package:fmodel/fmodel.dart';
import 'package:test/test.dart';

// State Repository
extension ApplicationStateStoredAggregateTestDsl<C, S, E> on Decider<C, S, E> {
  GivenStateRepositoryWhenStep<C, S, E> givenStateRepository(
    StateRepository<C, S, NoMetadata, NoMetadata> repository,
  ) => GivenStateRepositoryWhenStep(this, repository);

  GivenStateLockingRepositoryWhenStep<C, S, E, V>
  givenStateLockingRepository<V>(
    StateLockingRepository<C, S, V, NoMetadata, NoMetadata> repository,
  ) => GivenStateLockingRepositoryWhenStep(this, repository);

  GivenSagaAndStateRepositoryWhenStep<C, S, E> givenSagaAndStateRepository(
    SagaContract<E, C> saga,
    StateRepository<C, S, NoMetadata, NoMetadata> repository,
  ) => GivenSagaAndStateRepositoryWhenStep(this, saga, repository);
}

final class GivenStateRepositoryWhenStep<C, S, E> {
  const GivenStateRepositoryWhenStep(this._decider, this._repository);

  final Decider<C, S, E> _decider;
  final StateRepository<C, S, NoMetadata, NoMetadata> _repository;

  GivenStateRepositoryThenStep<C, S, E> whenCommand(C command) =>
      GivenStateRepositoryThenStep(_decider, _repository, command);
}

final class GivenStateRepositoryThenStep<C, S, E> {
  const GivenStateRepositoryThenStep(
    this._decider,
    this._repository,
    this._command,
  );

  final Decider<C, S, E> _decider;
  final StateRepository<C, S, NoMetadata, NoMetadata> _repository;
  final C _command;

  Future<void> thenState(S expected) async {
    final resultingState = await createStateStoredAggregate(
      decider: _decider,
      stateRepository: _repository,
    ).handle(_command);

    expect(resultingState, expected);
  }
}

// State Locking Repository

final class GivenStateLockingRepositoryWhenStep<C, S, E, V> {
  const GivenStateLockingRepositoryWhenStep(this._decider, this._repository);

  final Decider<C, S, E> _decider;
  final StateLockingRepository<C, S, V, NoMetadata, NoMetadata> _repository;

  GivenStateLockingRepositoryThenStep<C, S, E, V> whenCommand(C command) =>
      GivenStateLockingRepositoryThenStep(_decider, _repository, command);
}

final class GivenStateLockingRepositoryThenStep<C, S, E, V> {
  const GivenStateLockingRepositoryThenStep(
    this._decider,
    this._repository,
    this._command,
  );

  final Decider<C, S, E> _decider;
  final StateLockingRepository<C, S, V, NoMetadata, NoMetadata> _repository;
  final C _command;

  Future<void> thenStateAndVersion((S, V) expected) async {
    final resultingStateAndVersion = await createStateStoredLockingAggregate(
      decider: _decider,
      stateRepository: _repository,
    ).handleOptimistically(_command);

    expect(resultingStateAndVersion, expected);
  }
}

// Saga + State Repository

final class GivenSagaAndStateRepositoryWhenStep<C, S, E> {
  const GivenSagaAndStateRepositoryWhenStep(
    this._decider,
    this._saga,
    this._repository,
  );

  final Decider<C, S, E> _decider;
  final SagaContract<E, C> _saga;
  final StateRepository<C, S, NoMetadata, NoMetadata> _repository;

  GivenSagaAndStateRepositoryThenStep<C, S, E> whenCommand(C command) =>
      GivenSagaAndStateRepositoryThenStep(
        _decider,
        _saga,
        _repository,
        command,
      );
}

final class GivenSagaAndStateRepositoryThenStep<C, S, E> {
  const GivenSagaAndStateRepositoryThenStep(
    this._decider,
    this._saga,
    this._repository,
    this._command,
  );

  final Decider<C, S, E> _decider;
  final SagaContract<E, C> _saga;
  final StateRepository<C, S, NoMetadata, NoMetadata> _repository;
  final C _command;

  Future<void> thenState(S expected) async {
    final resultingState = await createStateStoredOrchestratingAggregate(
      decider: _decider,
      saga: _saga,
      stateRepository: _repository,
    ).handle(_command);

    expect(resultingState, expected);
  }
}
