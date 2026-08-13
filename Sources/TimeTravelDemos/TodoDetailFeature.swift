import ComposableArchitecture
import SwiftUI

/// Editing screen for a single todo: title, completion, and description.
@Reducer
public struct TodoDetailFeature {
  @ObservableState
  public struct State: Equatable {
    public var todo: Todo
    public init(todo: Todo) { self.todo = todo }
  }

  public enum Action: BindableAction {
    case binding(BindingAction<State>)
  }

  public init() {}

  public var body: some ReducerOf<Self> {
    BindingReducer()
  }
}

public struct TodoDetailView: View {
  @Bindable var store: StoreOf<TodoDetailFeature>

  public init(store: StoreOf<TodoDetailFeature>) {
    self.store = store
  }

  public var body: some View {
    Form {
      Section("Title") {
        TextField("Title", text: $store.todo.title)
      }
      Section("Description") {
        TextField("Description", text: $store.todo.notes, axis: .vertical)
          .lineLimit(4...10)
      }
      Section {
        Toggle("Completed", isOn: $store.todo.isComplete)
      }
    }
    .navigationTitle("Edit Todo")
  }
}

#Preview {
  NavigationStack {
    TodoDetailView(
      store: Store(
        initialState: TodoDetailFeature.State(
          todo: Todo(id: UUID(), title: "Buy milk", notes: "2% organic")
        )
      ) {
        TodoDetailFeature()
      }
    )
  }
}
