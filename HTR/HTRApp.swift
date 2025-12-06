//
//  HTRApp.swift
//  HTR
//
//  Created by Gavin You on 2025-12-05.
//

import SwiftUI

@main
struct HTRApp: App {
    @StateObject private var planStore = PlanStore()

    var body: some Scene {
        WindowGroup {
            ContentView()
                .environmentObject(planStore)
        }
    }
}
