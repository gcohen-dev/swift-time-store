import ComposableArchitecture
import TimeTravelCore

// Deep observation-identity refresh so time-travel scrubbing updates nested /
// pushed screens (not just the root). Each level bumps its own identity and
// recurses into its `@ObservableState` children. An enum's `_$id` derives from
// its associated value's `_$id`, so bumping the leaf propagates up.

extension CounterFeature.State: TimeTravelIdentityRefreshing {
  public mutating func refreshTimeTravelIdentity() {
    _$willModify()
  }
}

extension TodoDetailFeature.State: TimeTravelIdentityRefreshing {
  public mutating func refreshTimeTravelIdentity() {
    _$willModify()
  }
}

extension TodosFeature.State: TimeTravelIdentityRefreshing {
  public mutating func refreshTimeTravelIdentity() {
    _$willModify()
    detail?.refreshTimeTravelIdentity()
  }
}

extension DemosFeature.Path.State: TimeTravelIdentityRefreshing {
  public mutating func refreshTimeTravelIdentity() {
    switch self {
    case var .counter(state):
      state.refreshTimeTravelIdentity()
      self = .counter(state)
    case var .todos(state):
      state.refreshTimeTravelIdentity()
      self = .todos(state)
    }
  }
}

extension DemosFeature.State: TimeTravelIdentityRefreshing {
  public mutating func refreshTimeTravelIdentity() {
    _$willModify()
    for id in path.ids {
      path[id: id]?.refreshTimeTravelIdentity()
    }
  }
}
