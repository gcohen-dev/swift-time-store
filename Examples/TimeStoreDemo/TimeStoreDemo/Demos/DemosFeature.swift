import ComposableArchitecture
import SwiftUI

/// Root of the demo app: a menu that navigates to each demo (Counter, Todos).
/// This is what time-travel wraps, so scrubbing covers navigation and every
/// child feature.
@Reducer
public struct DemosFeature {
  @ObservableState
  public struct State {
    public var path = StackState<Path.State>()
    public init() {}
  }

  public enum Action: BindableAction {
    case binding(BindingAction<State>)
    case counterButtonTapped
    case path(StackActionOf<Path>)
    case todosButtonTapped
  }

  @Reducer
    public enum Path {
    case counter(CounterFeature)
    case todos(TodosFeature)
  }

  public init() {}

  public var body: some ReducerOf<Self> {
    BindingReducer()
    Reduce { state, action in
      switch action {
      case .binding:
          return .none
      case .counterButtonTapped:
        state.path.append(.counter(CounterFeature.State()))
        return .none
      case .path:
        return .none
      case .todosButtonTapped:
        state.path.append(.todos(TodosFeature.State()))
        return .none
      }
    }
    .forEach(\.path, action: \.path)
  }
}

public struct DemosView: View {
  @Bindable var store: StoreOf<DemosFeature>

  public init(store: StoreOf<DemosFeature>) {
    self.store = store
  }

  public var body: some View {
    NavigationStack(path: $store.scope(state: \.path, action: \.path)) {
      List {
        Section("Demos") {
          Button { store.send(.counterButtonTapped) } label: {
            row(title: "Counter", subtitle: "The classic increment/decrement", systemImage: "plusminus.circle")
          }
          .accessibilityIdentifier("CounterDemoRow")
          Button { store.send(.todosButtonTapped) } label: {
            row(title: "Todos", subtitle: "A full todo list with editable detail", systemImage: "checklist")
          }
        }
      }
      .buttonStyle(.plain)
      .navigationTitle("TimeTravel Demos")
    } destination: { store in
      switch store.case {
      case let .counter(store):
        CounterView(store: store)
      case let .todos(store):
        TodosView(store: store)
      }
    }
  }

  private func row(title: String, subtitle: String, systemImage: String) -> some View {
    HStack(spacing: 12) {
      Image(systemName: systemImage)
        .font(.title2)
        .foregroundStyle(Color.accentColor)
        .frame(width: 32)
      VStack(alignment: .leading, spacing: 2) {
        Text(title).foregroundStyle(.primary)
        Text(subtitle).font(.caption).foregroundStyle(.secondary)
      }
      Spacer()
      Image(systemName: "chevron.right")
        .font(.caption.weight(.semibold))
        .foregroundStyle(.tertiary)
    }
  }
}

#Preview {
  DemosView(store: Store(initialState: DemosFeature.State()) { DemosFeature() })
}
