// swift-tools-version: 6.0
import PackageDescription

let package = Package(
  name: "TimeTravelKit",
  platforms: [.iOS(.v17), .macOS(.v14)],
  products: [
    .library(name: "TimeTravelCore", targets: ["TimeTravelCore"]),
    .library(name: "TimeTravelUI", targets: ["TimeTravelUI"]),
    .library(name: "TimeTravelDemos", targets: ["TimeTravelDemos"]),
  ],
  dependencies: [
    .package(
      url: "https://github.com/pointfreeco/swift-composable-architecture",
      from: "1.23.2"
    ),
    .package(url: "https://github.com/pointfreeco/swift-custom-dump", from: "1.3.2"),
  ],
  targets: [
    .target(
      name: "TimeTravelCore",
      dependencies: [
        .product(name: "ComposableArchitecture", package: "swift-composable-architecture"),
        .product(name: "CustomDump", package: "swift-custom-dump"),
      ]
    ),
    .target(
      name: "TimeTravelUI",
      dependencies: ["TimeTravelCore"]
    ),
    .target(
      name: "TimeTravelDemos",
      dependencies: [
        "TimeTravelCore",
        .product(name: "ComposableArchitecture", package: "swift-composable-architecture"),
      ]
    ),
    .testTarget(
      name: "TimeTravelCoreTests",
      dependencies: ["TimeTravelCore"]
    ),
    .testTarget(
      name: "TimeTravelDemosTests",
      dependencies: ["TimeTravelDemos"]
    ),
  ]
)
