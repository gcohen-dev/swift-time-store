import ComposableArchitecture
import SwiftUI

/// A full todo list — seeded, with add, swipe-to-delete, inline complete-toggle,
/// and tap-through to an editable detail sheet.
///
/// It also has a **search bar with a planted bug**: every keystroke fires an
/// async "server" search that is **not cancellable**, and the response handler
/// **blindly assigns** whatever comes back. Because the fake ``SearchClient``
/// makes shorter queries respond slower, an earlier, shorter-prefix response
/// lands *after* the newest one and overwrites it — so the list shows stale
/// results for a query you already moved on from. Scrub the time-travel slider,
/// tap the trailing `searchResponse` action, and its diff shows
/// `lastSearchedQuery` reverting to an old query: the culprit in one glance.
///
/// The fix (left out on purpose): add
/// `.cancellable(id: CancelID.search, cancelInFlight: true)` to the effect,
/// and/or guard `query == state.searchQuery` before assigning in `searchResponse`.
@Reducer
public struct TodosFeature {
  @ObservableState
  public struct State: Equatable {
    public var todos: IdentifiedArrayOf<Todo>
    public var searchQuery = ""
    public var searchResults: IdentifiedArrayOf<Todo> = []
    /// The query the shown `searchResults` actually came back for; when it
    /// diverges from `searchQuery`, you're looking at stale data (the bug).
    public var lastSearchedQuery = ""
    @Presents public var detail: TodoDetailFeature.State?

    public init(
      todos: IdentifiedArrayOf<Todo>? = nil,
      detail: TodoDetailFeature.State? = nil
    ) {
      self.todos = todos ?? Self.seed
      self.detail = detail
    }

    /// What the list shows: all todos normally, or the (async) search results
    /// while searching.
    var displayedTodos: IdentifiedArrayOf<Todo> {
      searchQuery.isEmpty ? todos : searchResults
    }

    var isShowingStaleResults: Bool {
      !searchQuery.isEmpty && !lastSearchedQuery.isEmpty && lastSearchedQuery != searchQuery
    }

    static var seed: IdentifiedArrayOf<Todo> {
      [
        Todo(id: UUID(0), title: "Buy groceries", notes: "Milk, eggs, bread"),
        Todo(id: UUID(1), title: "Ship the release", notes: "Cut the tag and upload"),
        Todo(id: UUID(2), title: "Call the dentist", isComplete: true),
        Todo(id: UUID(3), title: "Water the plants"),
      ]
    }
  }

  public enum Action: BindableAction {
    case addButtonTapped
    case binding(BindingAction<State>)
    case deleteTapped(Todo.ID)
    case detail(PresentationAction<TodoDetailFeature.Action>)
    case searchResponse(query: String, todos: [Todo])
    case todoTapped(Todo.ID)
    case toggleTapped(Todo.ID)
  }

  @Dependency(\.searchClient) var searchClient
  @Dependency(\.uuid) var uuid

  public init() {}

  public var body: some ReducerOf<Self> {
    CombineReducers {
      BindingReducer()

      Reduce { state, action in
        switch action {
        case .addButtonTapped:
          let todo = Todo(id: uuid(), title: "New Todo")
          state.todos.append(todo)
          state.detail = TodoDetailFeature.State(todo: todo)
          return .none

        case .binding:
          return .none

        case let .deleteTapped(id):
          state.todos.remove(id: id)
          state.searchResults.remove(id: id)
          return .none

        case .detail(.dismiss):
          guard let edited = state.detail?.todo else { return .none }
          state.todos[id: edited.id] = edited
          if state.searchResults[id: edited.id] != nil {
            state.searchResults[id: edited.id] = edited
          }
          return .none

        case .detail:
          return .none

        case let .searchResponse(query, todos):
          // BUG: assigns unconditionally, even if `query` is no longer current.
          state.searchResults = IdentifiedArray(uniqueElements: todos)
          state.lastSearchedQuery = query
          return .none

        case let .todoTapped(id):
          guard let todo = state.displayedTodos[id: id] else { return .none }
          state.detail = TodoDetailFeature.State(todo: todo)
          return .none

        case let .toggleTapped(id):
          state.todos[id: id]?.isComplete.toggle()
          if state.searchResults[id: id] != nil {
            state.searchResults[id: id]?.isComplete.toggle()
          }
          return .none
        }
      }
    }
    .onChange(of: \.searchQuery) { _, query in
      Reduce { state, _ in
        guard !query.isEmpty else {
          state.searchResults = []
          state.lastSearchedQuery = ""
          return .none
        }
        return .run { [searchClient, todos = state.todos] send in
          let results = try await searchClient.search(query, Array(todos))
          await send(.searchResponse(query: query, todos: results))
        }
        // BUG: no `.cancellable(id:cancelInFlight:)`, so every in-flight request
        // survives and responses can land out of order.
      }
    }
    .ifLet(\.$detail, action: \.detail) {
      TodoDetailFeature()
    }
  }
}

public struct TodosView: View {
  @Bindable var store: StoreOf<TodosFeature>

  public init(store: StoreOf<TodosFeature>) {
    self.store = store
  }

  public var body: some View {
    List {
      if store.isShowingStaleResults {
        Section {
          Label(
            "Showing results for “\(store.lastSearchedQuery)”, but you searched “\(store.searchQuery)”.",
            systemImage: "exclamationmark.triangle.fill"
          )
          .foregroundStyle(.orange)
          .font(.footnote)
        }
      }

      Section {
        if store.displayedTodos.isEmpty {
          Text(store.searchQuery.isEmpty ? "No todos yet." : "No matches.")
            .foregroundStyle(.secondary)
        } else {
          ForEach(store.displayedTodos) { todo in
            Button {
              store.send(.todoTapped(todo.id))
            } label: {
              row(todo)
            }
            .buttonStyle(.plain)
            .swipeActions {
              Button(role: .destructive) {
                store.send(.deleteTapped(todo.id))
              } label: {
                Label("Delete", systemImage: "trash")
              }
            }
          }
        }
      }
    }
    .searchable(text: $store.searchQuery, prompt: "Search todos")
    .navigationTitle("Todos")
    .toolbar {
      ToolbarItem(placement: .primaryAction) {
        Button { store.send(.addButtonTapped) } label: {
          Image(systemName: "plus")
        }
      }
    }
    .sheet(item: $store.scope(state: \.detail, action: \.detail)) { detailStore in
      NavigationStack {
        TodoDetailView(store: detailStore)
      }
    }
  }

  private func row(_ todo: Todo) -> some View {
    HStack(spacing: 12) {
      Button {
        store.send(.toggleTapped(todo.id))
      } label: {
        Image(systemName: todo.isComplete ? "checkmark.circle.fill" : "circle")
          .foregroundStyle(todo.isComplete ? Color.accentColor : .secondary)
      }
      .buttonStyle(.plain)

      VStack(alignment: .leading, spacing: 2) {
        Text(todo.title.isEmpty ? "Untitled" : todo.title)
          .strikethrough(todo.isComplete)
          .foregroundStyle(.primary)
        if !todo.notes.isEmpty {
          Text(todo.notes)
            .font(.caption)
            .foregroundStyle(.secondary)
            .lineLimit(1)
        }
      }
      Spacer()
      Image(systemName: "chevron.right")
        .font(.caption.weight(.semibold))
        .foregroundStyle(.tertiary)
    }
  }
}

#Preview {
  NavigationStack {
    TodosView(store: Store(initialState: TodosFeature.State()) { TodosFeature() })
  }
}
