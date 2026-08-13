//
//  TimeStoreDemoApp.swift
//  TimeStoreDemo
//
//  Created by Guy Cohen on 13/08/2026.
//
//  Deviation from the stock Xcode template: this target's Default Actor
//  Isolation build setting is `nonisolated` (SWIFT_DEFAULT_ACTOR_ISOLATION =
//  Unspecified), not the `MainActor` default Xcode 26 gives new targets.
//  That works around a Swift compiler / TCA `@Reducer` macro circular
//  reference that a MainActor-default target trips as soon as it compiles
//  a reducer — see Sources/ComposableTimeStore/Documentation.docc/Troubleshooting.md.
//  TimeStore itself imposes no such requirement; this is the *only*
//  deviation from the stock template in this project. Everything else —
//  SWIFT_APPROACHABLE_CONCURRENCY = YES, SWIFT_VERSION, deployment target,
//  etc. — is untouched, so don't copy this one setting into an app that
//  isn't hitting the same compiler bug without reading the article first.
//

import ComposableArchitecture
import ComposableTimeStore
import SwiftUI

@main
struct TimeStoreDemoApp: App {
  @State private var store: StoreOf<TimeTravelFeature<DemosFeature>> =
    TimeStore(initialState: DemosFeature.State()) { DemosFeature() }

  var body: some Scene {
    WindowGroup {
      DemosView(store: store.scope(state: \.self, action: \.app))
        .timeTravel(store)
    }
  }
}
