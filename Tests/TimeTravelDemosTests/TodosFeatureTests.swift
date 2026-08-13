import ComposableArchitecture
import Foundation
import Testing

@testable import TimeTravelDemos

@MainActor
@Suite struct TodosFeatureTests {
  /// Proves the planted search bug deterministically: an earlier, shorter query
  /// ("c") responds *slower* than the newer one ("ca"), lands last, and
  /// overwrites the results — so the list ends up stale (showing "c"'s matches
  /// while the field says "ca").
  @Test func staleSearchResponseOverwritesNewerOne() async {
    let clock = TestClock()
    let store = TestStore(initialState: TodosFeature.State()) {
      TodosFeature()
    } withDependencies: {
      $0.searchClient = .delayed(using: clock)
    }
    store.exhaustivity = .off

    await store.send(\.binding.searchQuery, "c")   // 1 char → 1.25s
    await store.send(\.binding.searchQuery, "ca")  // 2 chars → 1.0s

    await clock.advance(by: .seconds(1.0))   // "ca" lands first (correct: 1 match)
    await store.receive(\.searchResponse)

    await clock.advance(by: .seconds(0.25))  // "c" lands later and clobbers
    await store.receive(\.searchResponse)

    #expect(store.state.searchQuery == "ca")
    #expect(store.state.lastSearchedQuery == "c")   // ← stale: the bug
    // "c" matches "Buy groceries" + "Call the dentist"; "ca" matches only the latter.
    #expect(store.state.searchResults.count == 2)
  }

  @Test func addCreatesTodoAndOpensDetail() async {
    let store = TestStore(initialState: TodosFeature.State(todos: [])) {
      TodosFeature()
    } withDependencies: {
      $0.uuid = .incrementing
    }
    await store.send(.addButtonTapped) {
      $0.todos = [Todo(id: UUID(0), title: "New Todo")]
      $0.detail = TodoDetailFeature.State(todo: Todo(id: UUID(0), title: "New Todo"))
    }
  }

  @Test func clearingSearchRestoresAllTodos() async {
    let clock = TestClock()
    let store = TestStore(initialState: TodosFeature.State()) {
      TodosFeature()
    } withDependencies: {
      $0.searchClient = .delayed(using: clock)
    }
    store.exhaustivity = .off

    await store.send(\.binding.searchQuery, "ca")
    await clock.advance(by: .seconds(1.0))
    await store.receive(\.searchResponse)

    await store.send(\.binding.searchQuery, "")
    #expect(store.state.searchResults.isEmpty)
    #expect(store.state.lastSearchedQuery == "")
    #expect(store.state.displayedTodos == store.state.todos)
  }

  @Test func toggleFlipsTheTappedTodo() async {
    let store = TestStore(initialState: TodosFeature.State()) {
      TodosFeature()
    }
    store.exhaustivity = .off

    let tappedID = store.state.todos[0].id
    await store.send(.toggleTapped(tappedID))

    #expect(store.state.todos[id: tappedID]?.isComplete == true)
  }
}
