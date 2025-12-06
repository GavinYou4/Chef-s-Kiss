//
//  ContentView.swift
//  HTR
//
//  Created by Gavin You on 2025-12-05.
//

import SwiftUI

struct ContentView: View {
    @AppStorage("selectedTab") private var selectedTab: Int = 2
    @EnvironmentObject var planStore: PlanStore
    
    let numTabs = 3
    let minDragTranslationForSwipe: CGFloat = 50
    
    var body: some View {
        TabView(selection: $selectedTab) {
            NavigationStack {
                SettingsView()
            }.tabItem {
                Image(systemName: "gear")
                Text("Preferences")
            }.tag(2)
            NavigationStack {
                HomeView()
            }.tabItem {
                Image(systemName: "house")
                Text("Home")
            }.tag(1)
            NavigationStack {
                ShoppingListView()
            }.tabItem {
                Image(systemName: "cart.fill")
                Text("Shopping List")
            }.tag(0)
        }
        .indexViewStyle(.page(backgroundDisplayMode: .always))
        .accentColor(Color.turquoise)
        .onReceive(NotificationCenter.default.publisher(for: Notification.Name("ShowHomeTab"))) { _ in
            print("[ContentView] ShowHomeTab notification received; switching to Home tab")
            selectedTab = 1
        }
        .onReceive(planStore.$currentPlan) { newPlan in
            if newPlan != nil {
                print("[ContentView] planStore.currentPlan changed; switching to Home tab")
                selectedTab = 1
            }
        }
    }
}

#Preview {
    ContentView()
}
