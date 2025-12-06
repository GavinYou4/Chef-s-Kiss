//
//  HomeView.swift
//  HTR
//
//  Created by Gavin You on 2025-12-06.
//

import SwiftUI

struct HomeView: View {
    @EnvironmentObject var planStore: PlanStore
    @State private var notifier: NSObjectProtocol? = nil

    var body: some View {
        NavigationStack {
            List {
                if let plan = planStore.currentPlan {
                    Section(header: Text("Week plan")
                        .foregroundColor(.primary)) {
                        ForEach(plan.plan) { day in
                            NavigationLink(destination: DayDetailView(day: day, currency: plan.currency)) {
                                HStack {
                                    Text("Day \(day.day)")
                                        .foregroundColor(.primary)
                                    Spacer()
                                    if let cost = day.totalDailyCostValue {
                                        Text(String(format: "$%.2f", cost))
                                            .foregroundColor(.turquoise)
                                    }
                                }
                            }
                            .listRowBackground(Color(.secondarySystemBackground))
                        }
                    }
                } else {
                    Text("No plan available. Generate one in Settings.")
                        .foregroundColor(.secondary)
                }
            }
            .navigationTitle("Chef's Kiss")
            .onAppear {
                print("[HomeView] onAppear: currentPlan=\(planStore.currentPlan == nil ? "nil" : "has plan")")
                notifier = NotificationCenter.default.addObserver(forName: Notification.Name("PlanStoreSaved"), object: nil, queue: .main) { _ in
                    print("[HomeView] PlanStoreSaved notification received")
                    self.planStore.objectWillChange.send()
                }
            }
            .onDisappear {
                if let n = notifier { NotificationCenter.default.removeObserver(n) }
            }
            .onReceive(planStore.$currentPlan) { newPlan in
                let count = newPlan?.plan.count ?? 0
                print("[HomeView] onReceive plan change: \(newPlan == nil ? "nil" : "has plan with \(count) days")")
            }
            .toolbar {
                // Removed refresh button as requested
            }
        }
    }
}

struct DayDetailView: View {
    let day: DayPlan
    let currency: String?

    var body: some View {
        List {
            Section(header: Text("Meals")
                .foregroundColor(.primary)) {
                ForEach(day.meals) { meal in
                    NavigationLink(destination: MealDetailView(meal: meal, currency: currency)) {
                        VStack(alignment: .leading) {
                            Text("\(meal.name) @ \(meal.time ?? "—")")
                                .font(.headline)
                                .foregroundColor(.primary)
                            Text(meal.recipe ?? "")
                                .font(.caption)
                                .foregroundColor(.secondary)
                                .lineLimit(2)
                        }
                    }
                    .listRowBackground(Color(.secondarySystemBackground))
                }
            }

            if let shopping = day.shopping_list {
                Section(header: Text("Shopping for this day (as provided)")
                    .foregroundColor(.primary)) {
                    ForEach(shopping) { item in
                        HStack {
                            Text(item.item)
                                .foregroundColor(.primary)
                            Spacer()
                            if let qty = item.qty {
                                Text(qty).foregroundColor(.secondary)
                            }
                            if let cost = item.estimatedCostValue {
                                Text(String(format: "$%.2f", cost)).foregroundColor(.turquoise)
                            }
                        }
                    }
                    .listRowBackground(Color(.secondarySystemBackground))
                }
            }

            if let total = day.totalDailyCostValue {
                Section(header: Text("Totals")
                    .foregroundColor(.primary)) {
                    Text(String(format: "Estimated total: %@%.2f", currency ?? "$", total))
                        .foregroundColor(.turquoise)
                }
            }
        }
        .navigationTitle("Day \(day.day)")
    }
}

struct MealDetailView: View {
    let meal: Meal
    let currency: String?

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 12) {
                Text("\(meal.name) @ \(meal.time ?? "—")")
                    .font(.title2)
                    .bold()
                    .foregroundColor(.primary)

                if let cost = meal.estimatedCostValue {
                    Text(String(format: "Estimated cost: %@%.2f", currency ?? "$", cost))
                        .font(.subheadline)
                        .foregroundColor(.turquoise)
                }

                Text("Recipe")
                    .font(.headline)
                    .foregroundColor(.primary)
                Text(meal.recipe ?? "")
                    .font(.body)
                    .foregroundColor(.primary)

                if let ingredients = meal.ingredients, !ingredients.isEmpty {
                    Text("Ingredients")
                        .font(.headline)
                        .foregroundColor(.primary)
                    ForEach(ingredients, id: \._itemKey) { ing in
                        HStack {
                            Text(ing.item)
                                .foregroundColor(.primary)
                            Spacer()
                            Text(ing.qty ?? "")
                                .foregroundColor(.secondary)
                        }
                    }
                }

                if let prep = meal.prep_minutes {
                    Text("Prep time: \(prep) minutes")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }

                Spacer()
            }
            .padding()
        }
        .navigationTitle(meal.name)
    }
}

private extension Ingredient {
    var _itemKey: String { "\(item)-\(qty ?? "")" }
}

#Preview {
    HomeView()
}
