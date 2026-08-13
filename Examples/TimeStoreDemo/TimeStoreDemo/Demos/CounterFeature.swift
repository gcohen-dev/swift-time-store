import ComposableArchitecture
import SwiftUI

/// The original counter, kept as its own demo.
@Reducer
public struct CounterFeature {
  @ObservableState
  public struct State: Equatable {
    public var count = 0
    public init(count: Int = 0) { self.count = count }
  }

  public enum Action {
    case decrementTapped
    case incrementTapped
  }

  public init() {}

  public var body: some ReducerOf<Self> {
    Reduce { state, action in
      switch action {
      case .decrementTapped: state.count -= 1; return .none
      case .incrementTapped: state.count += 1; return .none
      }
    }
  }
}

public struct CounterView: View {
  let store: StoreOf<CounterFeature>

  public init(store: StoreOf<CounterFeature>) {
    self.store = store
  }

  public var body: some View {
    VStack(spacing: 24) {
      Text("\(store.count)").font(.system(size: 72, weight: .bold, design: .rounded))
        .contentTransition(.numericText())
      HStack(spacing: 40) {
        Button { store.send(.decrementTapped) } label: {
          Image(systemName: "minus.circle.fill")
        }
        Button { store.send(.incrementTapped) } label: {
          Image(systemName: "plus.circle.fill")
        }
        .accessibilityIdentifier("IncrementButton")
      }
      .font(.system(size: 44))
    }
    .padding()
    .navigationTitle("Counter")
  }
}

#Preview {
  NavigationStack {
    CounterView(store: Store(initialState: CounterFeature.State()) { CounterFeature() })
  }
}
