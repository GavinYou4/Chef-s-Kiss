//
//  PlanStore.swift
//  HTR
//
//  Created by Gavin You on 2025-12-06.
//

// PlanStore.swift
// Holds the current WeekPlan and persists it to UserDefaults

import SwiftUI
import Foundation

@MainActor
final class PlanStore: ObservableObject {
    @Published var currentPlan: WeekPlan?
    private let defaultsKey = "HTR.weekPlan.json"

    init() {
        load()
    }

    func save(plan: WeekPlan) {
        // Update synchronously on main actor so SwiftUI sees changes immediately
        self.objectWillChange.send()
        self.currentPlan = plan

        do {
            let encoder = JSONEncoder()
            encoder.outputFormatting = [.prettyPrinted]
            let data = try encoder.encode(plan)
            UserDefaults.standard.setValue(String(data: data, encoding: .utf8), forKey: defaultsKey)
            print("[PlanStore] Saved plan with \(plan.plan.count) days")
            NotificationCenter.default.post(name: Notification.Name("PlanStoreSaved"), object: nil)
        } catch {
            print("[PlanStore] Failed to save plan: \(error)")
        }
    }

    func load() {
        guard let json = UserDefaults.standard.string(forKey: defaultsKey) else { return }
        do {
            let data = Data(json.utf8)
            let decoder = JSONDecoder()
            let plan = try decoder.decode(WeekPlan.self, from: data)
            self.objectWillChange.send()
            self.currentPlan = plan
            print("[PlanStore] Loaded plan with \(plan.plan.count) days")
        } catch {
            print("[PlanStore] Failed to load plan: \(error)")
        }
    }

    func clear() {
        self.objectWillChange.send()
        self.currentPlan = nil
        UserDefaults.standard.removeObject(forKey: defaultsKey)
    }
}
