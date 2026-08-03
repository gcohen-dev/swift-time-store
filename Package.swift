// swift-tools-version: 6.0
import PackageDescription

let package = Package(
  name: "TimeTravelKit",
  platforms: [.iOS(.v17), .macOS(.v14)],
  products: [
    .library(name: "TimeTravelCore", targets: ["TimeTravelCore"]),
    .library(name: "TimeTravelUI", targets: ["TimeTravelUI"]),
  ],
  dependencies: [
    .package(path: "/Users/coheng/Projects/swift-composable-architecture")
  ],
  targets: [
    .target(
      name: "TimeTravelCore",
      dependencies: [
        .product(name: "ComposableArchitecture", package: "swift-composable-architecture")
      ]
    ),
    .target(
      name: "TimeTravelUI",
      dependencies: ["TimeTravelCore"]
    ),
    .testTarget(
      name: "TimeTravelCoreTests",
      dependencies: ["TimeTravelCore"]
    ),
  ]
)
