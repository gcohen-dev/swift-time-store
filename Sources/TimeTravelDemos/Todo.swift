import Foundation

/// A todo the user can create, complete, and edit (title + description).
public struct Todo: Identifiable, Equatable, Sendable {
  public let id: UUID
  public var title: String
  public var notes: String
  public var isComplete: Bool

  public init(
    id: UUID,
    title: String = "",
    notes: String = "",
    isComplete: Bool = false
  ) {
    self.id = id
    self.title = title
    self.notes = notes
    self.isComplete = isComplete
  }
}
