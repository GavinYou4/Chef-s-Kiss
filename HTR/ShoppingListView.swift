// ShoppingListView.swift
// HTR

import SwiftUI

struct ShoppingListView: View {
    @EnvironmentObject var planStore: PlanStore

    var body: some View {
        NavigationStack {
            List {
                if let plan = planStore.currentPlan {
                    let items = aggregatedShopping(plan: plan)

                    Section(header: Text("Weekly shopping list")
                        .foregroundColor(.primary)) {
                        if items.isEmpty {
                            Text("No shopping items provided by the plan.")
                                .foregroundColor(.secondary)
                        } else {
                            ForEach(items.sorted(by: { $0.item < $1.item })) { item in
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
                                .listRowBackground(Color(.secondarySystemBackground))
                            }
                        }
                    }

                    Section {
                        let weeklyTotal: Double = plan.weekly_total?.value ?? items.compactMap { $0.estimatedCostValue }.reduce(0, +)
                        HStack {
                            Text("Weekly total")
                                .bold()
                                .foregroundColor(.primary)
                            Spacer()
                            Text(String(format: "$%.2f", weeklyTotal))
                                .bold()
                                .foregroundColor(.turquoise)
                        }
                        .listRowBackground(Color(.secondarySystemBackground))
                    }
                } else {
                    Text("No plan available. Generate one in Settings.")
                        .foregroundColor(.secondary)
                }
            }
            .navigationTitle("Shopping List")
        }
    }

    private func aggregatedShopping(plan: WeekPlan) -> [ShoppingItem] {
        // prefer root shopping_list when present
        if let root = plan.shopping_list, !root.isEmpty {
            return root
        }

        // otherwise aggregate per-day shopping lists
        var map: [String: (qty: String?, cost: Double?)] = [:]
        for day in plan.plan {
            guard let list = day.shopping_list else { continue }
            for item in list {
                let key = item.item
                let cost = item.estimatedCostValue
                if var existing = map[key] {
                    // merge qty if missing
                    let newQty: String?
                    if existing.qty == nil { newQty = item.qty } else { newQty = existing.qty }
                    let newCost = (existing.cost ?? 0) + (cost ?? 0)
                    map[key] = (qty: newQty, cost: newCost)
                } else {
                    map[key] = (qty: item.qty, cost: cost)
                }
            }
        }

        return map.map { ShoppingItem(item: $0.key, qty: $0.value.qty, estimated_cost: LossyDouble($0.value.cost)) }
    }
}

#Preview {
    NavigationStack {
        ShoppingListView()
    }
}
