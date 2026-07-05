/// Experimental application-layer orchestration APIs.
///
/// Exports aggregate, view, repository, metadata, action publishing, and saga
/// manager contracts. This surface is public for the current port, but remains
/// experimental until the application API is release-stabilized.
library;

export 'src/application/action_publisher.dart'
    show
        ActionPublisher,
        PublishActions,
        PublishActionsWithMetadata,
        createActionPublisher;
export 'src/application/ephemeral_view.dart'
    show EphemeralView, createEphemeralView;
export 'src/application/ephemeral_view_repository.dart'
    show EphemeralViewRepository;
export 'src/application/event_repository.dart'
    show
        EventLockingRepository,
        EventLockingRepositoryDefaults,
        EventRepository,
        EventRepositoryDefaults,
        FetchEventsLocking,
        LatestVersionProvider,
        SaveEventsAtVersion,
        SaveEventsWithProvider,
        createEventLockingRepository;
export 'src/application/event_sourcing_aggregate.dart'
    show
        EventComputation,
        EventOrchestratingComputation,
        EventSourcingAggregate,
        EventSourcingLockingAggregate,
        EventSourcingLockingOrchestratingAggregate,
        EventSourcingOrchestratingAggregate,
        createEventSourcingAggregate,
        createEventSourcingLockingAggregate,
        createEventSourcingLockingOrchestratingAggregate,
        createEventSourcingOrchestratingAggregate;
export 'src/application/function_types.dart' show ViewStateComputation;
export 'src/application/materialized_view.dart'
    show
        MaterializedLockingDeduplicationView,
        MaterializedLockingView,
        MaterializedView,
        createMaterializedLockingDeduplicationView,
        createMaterializedLockingView,
        createMaterializedView;
export 'src/application/metadata.dart' show MapMetadata, NoMetadata, noMetadata;
export 'src/application/saga_manager.dart' show SagaManager, createSagaManager;
export 'src/application/state_repository.dart'
    show
        StateLockingRepository,
        StateLockingRepositoryDefaults,
        StateRepository,
        StateRepositoryDefaults;
export 'src/application/state_stored_aggregate.dart'
    show
        StateComputation,
        StateOrchestratingComputation,
        StateStoredAggregate,
        StateStoredLockingAggregate,
        StateStoredLockingOrchestratingAggregate,
        StateStoredOrchestratingAggregate,
        createStateStoredAggregate,
        createStateStoredLockingAggregate,
        createStateStoredLockingOrchestratingAggregate,
        createStateStoredOrchestratingAggregate;
export 'src/application/view_state_repository.dart'
    show
        ViewStateLockingDeduplicationRepository,
        ViewStateLockingDeduplicationRepositoryDefaults,
        ViewStateLockingRepository,
        ViewStateLockingRepositoryDefaults,
        ViewStateRepository,
        ViewStateRepositoryDefaults;
