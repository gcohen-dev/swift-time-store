import Foundation
import Testing

/// Guards the layering the package's whole dependency story rests on: the
/// Core and UI targets must not depend on TCA, so consumers can take the
/// data layer and the overlay without pulling in TCA and swift-syntax.
@Suite struct NoTCADependencyTests {
  @Test func coreAndUITargetsDoNotImportComposableArchitecture() throws {
    let files = try Self.sourceFiles(inTargets: ["TimeStoreCore", "TimeStoreUI"])
    #expect(
      !files.isEmpty,
      "Found no Swift sources in TimeStoreCore/TimeStoreUI — the targets were probably renamed or moved, so this guard checked nothing."
    )

    var offenders: [String] = []
    for file in files {
      let source = try String(contentsOf: file, encoding: .utf8)
      if source.contains("import ComposableArchitecture") {
        offenders.append(file.lastPathComponent)
      }
    }
    offenders.sort()

    #expect(offenders.isEmpty, "These files must not import ComposableArchitecture: \(offenders)")
  }

  /// Walks up from this test file to the package root, then collects the
  /// Swift sources of the named targets.
  ///
  /// The root is found by looking for the directory that contains
  /// `Package.swift` — deliberately not by matching a directory name, so this
  /// keeps working when the package is extracted into its own repo and the
  /// enclosing directory is renamed.
  private static func sourceFiles(inTargets targets: [String]) throws -> [URL] {
    var root = URL(fileURLWithPath: #filePath).deletingLastPathComponent()
    while !FileManager.default.fileExists(
      atPath: root.appendingPathComponent("Package.swift").path
    ) {
      let parent = root.deletingLastPathComponent()
      guard parent != root else {
        throw PackageRootNotFound(startPath: URL(fileURLWithPath: #filePath).path)
      }
      root = parent
    }
    let sources = root.appendingPathComponent("Sources")
    return targets.flatMap { target -> [URL] in
      let dir = sources.appendingPathComponent(target)
      let walker = FileManager.default.enumerator(at: dir, includingPropertiesForKeys: nil)
      return (walker?.compactMap { $0 as? URL } ?? []).filter { $0.pathExtension == "swift" }
    }
  }

  private struct PackageRootNotFound: Error, CustomStringConvertible {
    let startPath: String

    var description: String {
      "Could not find a Package.swift by walking up from \(startPath) — package root detection failed."
    }
  }
}
