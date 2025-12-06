import Foundation

/// A decoder helper that supports numeric values encoded as numbers or strings.
struct LossyDouble: Codable {
    var value: Double?

    init(_ value: Double?) {
        self.value = value
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        if let doubleVal = try? container.decode(Double.self) {
            value = doubleVal
            return
        }
        if let stringVal = try? container.decode(String.self) {
            // strip non-numeric chars
            let filtered = stringVal.trimmingCharacters(in: .whitespacesAndNewlines)
            if let d = Double(filtered) {
                value = d
                return
            }
            // try removing $ and commas
            let sanitized = filtered.replacingOccurrences(of: "$", with: "").replacingOccurrences(of: ",", with: "")
            value = Double(sanitized)
            return
        }
        // fallback
        value = nil
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(value)
    }
}

struct WeekPlan: Codable {
    var plan: [DayPlan]
    var currency: String?
    var notes: String?
    // aggregated weekly shopping list (root)
    var shopping_list: [ShoppingItem]?
    var weekly_total: LossyDouble?
}

struct DayPlan: Codable, Identifiable {
    var id: Int { day }
    var day: Int
    var meals: [Meal]
    var shopping_days: [Int]?
    var shopping_list: [ShoppingItem]?
    var total_daily_cost: LossyDouble?

    // convenience accessor
    var totalDailyCostValue: Double? { total_daily_cost?.value }
}

struct Meal: Codable, Identifiable {
    var id: String { "\(name)-\(time ?? "")" }
    var name: String
    var time: String?
    var recipe: String?
    var ingredients: [Ingredient]?
    var estimated_cost: LossyDouble?
    var prep_minutes: Int?

    var estimatedCostValue: Double? { estimated_cost?.value }
}

struct Ingredient: Codable {
    var item: String
    var qty: String?
}

struct ShoppingItem: Codable, Identifiable {
    var id: String { item }
    var item: String
    var qty: String?
    var estimated_cost: LossyDouble?

    var estimatedCostValue: Double? { estimated_cost?.value }
}

extension WeekPlan {
    static func from(jsonString: String) throws -> WeekPlan {
        let data = Data(jsonString.utf8)
        let decoder = JSONDecoder()
        return try decoder.decode(WeekPlan.self, from: data)
    }
}
