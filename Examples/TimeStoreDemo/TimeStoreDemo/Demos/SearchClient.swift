import ComposableArchitecture
import Foundation

/// A fake async "search the server for todos matching a query" client that
/// filters the caller's own todos.
public struct SearchClient: Sendable {
  public var search: @Sendable (_ query: String, _ todos: [Todo]) async throws -> [Todo]

  public init(search: @escaping @Sendable (_ query: String, _ todos: [Todo]) async throws -> [Todo]) {
    self.search = search
  }
}

extension SearchClient: DependencyKey {
  /// Latency is *inversely* proportional to query length, so a shorter
  /// (earlier-typed) query responds **slower** than a longer (later-typed) one.
  /// Combined with the feature's missing request cancellation, this makes an
  /// out-of-order response overwrite deterministic — you don't have to win a
  /// race by hand to reproduce the bug.
  ///
  /// The clock is passed in (rather than read via `@Dependency` inside the
  /// closure) so tests can drive it with a `TestClock` and control response
  /// ordering exactly.
  public static func delayed(using clock: any Clock<Duration>) -> SearchClient {
    SearchClient { query, todos in
      let delay = Double(max(1, 6 - query.count)) * 0.25  // 1 char → 1.25s, 4 chars → 0.5s
      try await clock.sleep(for: .seconds(delay))
      let needle = query.lowercased()
      return todos.filter { needle.isEmpty || $0.title.lowercased().contains(needle) }
    }
  }

  public static let liveValue = SearchClient.delayed(using: ContinuousClock())
}

extension DependencyValues {
  public var searchClient: SearchClient {
    get { self[SearchClient.self] }
    set { self[SearchClient.self] = newValue }
  }
}
