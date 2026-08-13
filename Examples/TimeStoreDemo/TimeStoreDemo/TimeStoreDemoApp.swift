//
//  TimeStoreDemoApp.swift
//  TimeStoreDemo
//
//  Created by Guy Cohen on 13/08/2026.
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
