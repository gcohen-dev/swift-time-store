// swift-tools-version: 6.1
import PackageDescription

let package = Package(
  name: "swift-time-store",
  platforms: [.iOS(.v17), .macOS(.v14)],
  products: [
    .library(name: "TimeStoreCore", targets: ["TimeStoreCore"]),
    .library(name: "TimeStoreUI", targets: ["TimeStoreUI"]),
    .library(name: "ComposableTimeStore", targets: ["ComposableTimeStore"]),
    .library(name: "TimeTravelDemos", targets: ["TimeTravelDemos"]),
  ],
  dependencies: [
    .package(
      url: "https://github.com/pointfreeco/swift-composable-architecture",
      from: "1.23.2"
    ),
    .package(url: "https://github.com/pointfreeco/swift-custom-dump", from: "1.3.2"),
    .package(url: "https://github.com/swiftlang/swift-docc-plugin", from: "1.0.0"),
  ],
  targets: [
    .target(
      name: "TimeStoreCore",
      dependencies: [
        .product(name: "CustomDump", package: "swift-custom-dump")
      ]
    ),
    .target(
      name: "TimeStoreUI",
      dependencies: ["TimeStoreCore"]
    ),
    .target(
      name: "ComposableTimeStore",
      dependencies: [
        "TimeStoreCore",
        "TimeStoreUI",
        .product(name: "ComposableArchitecture", package: "swift-composable-architecture"),
        .product(name: "CustomDump", package: "swift-custom-dump"),
      ],
      resources: [
        .process("Resources/PrivacyInfo.xcprivacy")
      ]
    ),
    .target(
      name: "TimeTravelDemos",
      dependencies: [
        "TimeStoreCore",
        .product(name: "ComposableArchitecture", package: "swift-composable-architecture"),
      ]
    ),
    .testTarget(
      name: "TimeStoreCoreTests",
      dependencies: ["TimeStoreCore"]
    ),
    .testTarget(
      name: "ComposableTimeStoreTests",
      dependencies: ["ComposableTimeStore"]
    ),
    .testTarget(
      name: "TimeTravelDemosTests",
      dependencies: ["TimeTravelDemos"]
    ),
  ],
  swiftLanguageModes: [.v6]
)
