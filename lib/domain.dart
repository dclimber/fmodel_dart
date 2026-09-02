/// Stable functional domain modeling primitives.
///
/// Exports the core decider, saga, and view types.
///
/// It also exports their composition helpers.
library;

export 'src/domain/decider.dart'
    show Decider, DeciderCombineExt, DeciderContract, DeciderMapExt;
export 'src/domain/function_types.dart' show Decide, Evolve, React;
export 'src/domain/saga.dart'
    show Saga, SagaCombineExt, SagaContract, SagaMapExt, saga;
export 'src/domain/view.dart'
    show
        View,
        ViewCombineExt,
        ViewContract,
        ViewDimapOnStateExt,
        ViewMapLeftOnEventExt;
