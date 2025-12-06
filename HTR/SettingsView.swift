//
//  SettingsView.swift
//  HTR
//
//  Created by Gavin You on 2025-12-05.
//

import SwiftUI

struct SettingsView: View {
    enum Goal: String, CaseIterable, Identifiable {
        case lose = "Lose weight"
        case maintain = "Maintain weight"
        case gain = "Gain weight"
        var id: String { rawValue }
    }

    @EnvironmentObject var planStore: PlanStore

    @State private var selectedGoal: Goal = .maintain
    @State private var currentWeight: String = ""
    @State private var targetWeight: String = ""
    @State private var budgetPerWeek: String = ""
    @State private var shoppingFrequency: Int = 1
    @State private var mealsPerDay: Int = 3
    @State private var dietaryRestrictions: String = ""

    @State private var responseText: String = ""
    @State private var parsedPlan: WeekPlan?
    @State private var parseError: String?
    @State private var parseWarning: String?
    @State private var isLoading: Bool = false
    @AppStorage("selectedTab") private var selectedTab: Int = 2

    let aiService = AIService()

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 16) {
                HStack {
                    Image(systemName: "fork.knife")
                        .foregroundColor(.turquoise)
                        .font(.title)
                        .padding(8)
                        .background(Color(.secondarySystemBackground))
                        .cornerRadius(10)
                    Text("Meal Planner Settings")
                        .font(.largeTitle)
                        .bold()
                        .foregroundColor(.primary)
                    Spacer()
                }
                .padding(.bottom, 8)

                Group {
                    Text("Physical goals")
                        .font(.headline)
                        .foregroundColor(.primary)

                    Picker("Goal", selection: $selectedGoal) {
                        ForEach(Goal.allCases) { goal in
                            Text(goal.rawValue).tag(goal)
                        }
                    }
                    .pickerStyle(.segmented)
                    .accentColor(.turquoise)

                    HStack {
                        VStack(alignment: .leading) {
                            Text("Current weight (lbs)")
                                .font(.caption)
                                .foregroundColor(.secondary)
                            TextField("e.g. 150", text: $currentWeight)
                                .textFieldStyle(.roundedBorder)
                                .keyboardType(.decimalPad)
                                .accentColor(.turquoise)
                        }

                        VStack(alignment: .leading) {
                            Text("Target weight (lbs)")
                                .font(.caption)
                                .foregroundColor(.secondary)
                            TextField("e.g. 140", text: $targetWeight)
                                .textFieldStyle(.roundedBorder)
                                .keyboardType(.decimalPad)
                                .accentColor(.turquoise)
                        }
                    }
                }

                Divider()

                Group {
                    Text("Budget & shopping")
                        .font(.headline)
                        .foregroundColor(.primary)

                    VStack(alignment: .leading) {
                        Text("Budget per week (USD)")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        TextField("e.g. 40", text: $budgetPerWeek)
                            .textFieldStyle(.roundedBorder)
                            .keyboardType(.decimalPad)
                            .accentColor(.turquoise)
                    }

                    HStack {
                        Text("Shopping frequency (times/week)")
                            .foregroundColor(.primary)
                        Spacer()
                        Stepper("\(shoppingFrequency)", value: $shoppingFrequency, in: 1...7)
                            .accentColor(.turquoise)
                    }

                    HStack {
                        Text("Meals per day")
                            .foregroundColor(.primary)
                        Spacer()
                        Stepper("\(mealsPerDay)", value: $mealsPerDay, in: 1...6)
                            .accentColor(.turquoise)
                    }

                    VStack(alignment: .leading) {
                        Text("Dietary restrictions / preferences")
                            .font(.caption)
                            .foregroundColor(.secondary)
                        TextField("e.g. vegetarian, peanut allergy, none", text: $dietaryRestrictions)
                            .textFieldStyle(.roundedBorder)
                            .accentColor(.turquoise)
                    }
                }

                Divider()

                VStack(alignment: .leading, spacing: 8) {
                    Text("Generate")
                        .font(.headline)
                        .foregroundColor(.primary)

                    HStack(spacing: 12) {
                        Button(action: { Task { await generatePlan() } }) {
                            Text(isLoading ? "Generating…" : "Generate meal plan")
                                .frame(maxWidth: .infinity)
                                .padding()
                                .background(isLoading ? Color.gray : Color.turquoise)
                                .foregroundColor(.white)
                                .cornerRadius(12)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 12)
                                        .stroke(Color.turquoise, lineWidth: 2)
                                )
                        }
                        .disabled(isLoading || !isValidInputs())
                        .cornerRadius(12)
                    }

                    ProgressView()
                        .progressViewStyle(CircularProgressViewStyle(tint: .turquoise))
                        .opacity(isLoading ? 1 : 0)
                }

                Divider()

                // Removed AI Response raw section as it's not beneficial for users
                // VStack(alignment: .leading) {
                //     Text("AI Response (raw)")
                //         .font(.headline)
                //         .foregroundColor(.primary)
                //
                //     ScrollView {
                //         Text(responseText.isEmpty ? "No response yet" : responseText)
                //             .font(.system(.body, design: .monospaced))
                //             .padding(8)
                //             .frame(maxWidth: .infinity, alignment: .leading)
                //             .background(Color(.secondarySystemBackground))
                //             .cornerRadius(12)
                //             .overlay(
                //                 RoundedRectangle(cornerRadius: 12)
                //                     .stroke(Color.turquoise.opacity(0.3), lineWidth: 1)
                //             )
                //     }
                //     .frame(minHeight: 200)
                //     .cornerRadius(8)
                // }

                if let parsed = parsedPlan {
                    Divider()
                    Text("Parsed plan summary")
                        .font(.headline)
                        .foregroundColor(.primary)
                    ForEach(parsed.plan) { day in
                        VStack(alignment: .leading) {
                            Text("Day \(day.day) - Total: \(day.totalDailyCostValue.map { String(format: "%.2f", $0) } ?? "—") \(parsed.currency ?? "USD")")
                                .bold()
                                .foregroundColor(.primary)
                            ForEach(day.meals) { meal in
                                HStack(alignment: .top) {
                                    VStack(alignment: .leading) {
                                        Text("\(meal.name) @ \(meal.time ?? "—")")
                                            .font(.subheadline)
                                            .bold()
                                            .foregroundColor(.primary)
                                        Text(meal.recipe ?? "")
                                            .font(.caption)
                                            .foregroundColor(.secondary)
                                            .lineLimit(5)
                                    }
                                    Spacer()
                                    if let cost = meal.estimatedCostValue {
                                        Text(String(format: "$%.2f", cost))
                                            .font(.caption)
                                            .foregroundColor(.turquoise)
                                    }
                                }
                            }
                        }
                        .padding(12)
                        .background(Color(.secondarySystemBackground))
                        .cornerRadius(12)
                        .overlay(
                            RoundedRectangle(cornerRadius: 12)
                                .stroke(Color.turquoise.opacity(0.3), lineWidth: 1)
                        )
                        .padding(.vertical, 4)
                    }

                    if let rootShopping = parsed.shopping_list {
                        Divider()
                        Text("Aggregated weekly shopping list")
                            .font(.headline)
                            .foregroundColor(.primary)
                        ForEach(rootShopping) { item in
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
                            .padding(.vertical, 2)
                        }
                        if let weekly = parsed.weekly_total?.value {
                            HStack {
                                Text("Weekly total")
                                    .bold()
                                    .foregroundColor(.primary)
                                Spacer()
                                Text(String(format: "$%.2f", weekly))
                                    .bold()
                                    .foregroundColor(.turquoise)
                            }
                            .padding(.top)
                        }
                    }
                }

                if let parseWarning = parseWarning {
                    Divider()
                    HStack {
                        Image(systemName: "exclamationmark.triangle")
                            .foregroundColor(.orange)
                        Text("Warning: \(parseWarning)")
                            .font(.caption)
                            .foregroundColor(.orange)
                    }
                }

                if let parseError = parseError {
                    Divider()
                    HStack {
                        Image(systemName: "exclamationmark.circle")
                            .foregroundColor(.red)
                        Text("Parse error: \(parseError)")
                            .font(.caption)
                            .foregroundColor(.red)
                    }
                }

                Spacer()
            }
            .padding()
        }
        .navigationTitle("Settings")
        .toolbarBackground(.visible, for: .navigationBar)
        .toolbarColorScheme(.light, for: .navigationBar)
    }

    private func isValidInputs() -> Bool {
        !currentWeight.trimmingCharacters(in: .whitespaces).isEmpty &&
        !targetWeight.trimmingCharacters(in: .whitespaces).isEmpty &&
        !budgetPerWeek.trimmingCharacters(in: .whitespaces).isEmpty
    }

    private func generatePlan() async {
        await MainActor.run { isLoading = true }
        parsedPlan = nil
        parseError = nil
        responseText = ""

        // Start with an empty plan to build up day by day
        var currentPlan = WeekPlan(plan: [], currency: "USD", notes: "Generated meal plan", shopping_list: nil, weekly_total: nil)

        print("[SettingsView] Starting systematic 7-day generation...")

        // First, try to get multiple days in an initial call
        let initialPrompt = buildPrompt()
        let initialRaw = await aiService.getAIWeekPlan(prompt: initialPrompt, saveTo: planStore)
        await MainActor.run { responseText = initialRaw }

        // Try to parse the initial response
        if let parsedFromRaw = parseWeekPlanFlexible(initialRaw) {
            currentPlan = parsedFromRaw
            print("[SettingsView] Initial call parsed \(currentPlan.plan.count) days: \(currentPlan.plan.map { $0.day }.sorted())")
        } else {
            print("[SettingsView] Initial call failed to parse, using empty plan")
        }

        // Systematically fill in any missing days - one by one if needed
        let allRequiredDays = Set(1...7)
        var existingDays = Set(currentPlan.plan.map { $0.day })
        var remainingDays = allRequiredDays.subtracting(existingDays)

        print("[SettingsView] Days remaining to generate: \(remainingDays.sorted())")

        // Generate each missing day individually
        for day in remainingDays.sorted() {
            print("[SettingsView] Generating data for day \(day)...")

            let dayPrompt = buildSingleDayPrompt(for: day)
            let dayRaw = await aiService.getAIResponse(prompt: dayPrompt)

            // Update response text with day data
            await MainActor.run {
                responseText += "\n\n--- Day \(day) ---\n\(dayRaw)"
            }

            // Parse the day response and add to existing plan
            if let dayPlan = parseWeekPlanFlexible(dayRaw) {
                for dayData in dayPlan.plan {
                    // Remove if existing and add the new one
                    currentPlan.plan.removeAll { $0.day == dayData.day }
                    currentPlan.plan.append(dayData)
                    print("[SettingsView] Added day \(dayData.day) with \(dayData.meals.count) meals")
                }
            } else {
                print("[SettingsView] Failed to parse day \(day), will try to fill with generic data later")
                // Add an empty day as placeholder
                currentPlan.plan.append(DayPlan(day: day, meals: [], shopping_days: nil, shopping_list: nil, total_daily_cost: nil))
            }
        }

        // Sort the plan by day number to maintain order
        currentPlan.plan.sort { $0.day < $1.day }

        // Now currentPlan should have 7 days, possibly with some empty meals
        print("[SettingsView] Plan now has \(currentPlan.plan.count) days after individual generation")

        // Validate meal counts and expand if needed
        let anyEmptyDay = currentPlan.plan.contains { $0.meals.isEmpty }
        let anyWrongMealCount = currentPlan.plan.contains { $0.meals.count != mealsPerDay }
        if anyEmptyDay || anyWrongMealCount {
            print("[SettingsView] Some days need meal expansion, attempting to expand...")
            if let expanded = await attemptExpandMeals(currentPlan) {
                currentPlan = expanded
                print("[SettingsView] Successfully expanded meals for all days")
            } else {
                print("[SettingsView] Expansion failed; will continue with best-effort fill & diversification")
            }
        }

        // Diversify if needed
        currentPlan = await diversifyMealsIfNeeded(currentPlan)
        // Fill missing ingredients/recipes
        currentPlan = await fillMissingIngredients(currentPlan)
        // Aggregate shopping list
        currentPlan.shopping_list = aggregateShoppingFromMeals(currentPlan)
        // Recompute weekly total
        let weekly = currentPlan.plan.reduce(0.0) { acc, d in
            if let v = d.totalDailyCostValue { return acc + v }
            let mealSum = d.meals.compactMap { $0.estimatedCostValue }.reduce(0, +)
            return acc + mealSum
        }
        currentPlan.weekly_total = LossyDouble(weekly)

        parsedPlan = currentPlan
        // save and switch to Home tab
        await MainActor.run {
            planStore.save(plan: currentPlan)
            selectedTab = 1
        }
        NotificationCenter.default.post(name: Notification.Name("ShowHomeTab"), object: nil)
        parseWarning = "Plan saved"

        await MainActor.run { isLoading = false }
    }

    private func buildPrompt() -> String {
        let budgetText = (Double(budgetPerWeek) != nil) ? "Ensure the total weekly cost does not exceed $\(budgetPerWeek)." : ""

        let example = """
{"plan":[{"day":1,"meals":[{"name":"Greek Yogurt with Berries and Honey","time":"08:00","recipe":"1. Combine 1 cup greek yogurt with 1/2 cup mixed berries. 2. Drizzle with 1 tbsp honey. 3. Serve immediately.","ingredients":[{"item":"Greek yogurt","qty":"1 cup"},{"item":"Mixed berries","qty":"1/2 cup"},{"item":"Honey","qty":"1 tbsp"}],"estimated_cost":1.5,"prep_minutes":5},{"name":"Grilled Chicken Salad","time":"12:30","recipe":"1. Grill 150g chicken breast seasoned with salt and pepper. 2. Toss mixed greens with olive oil and vinegar. 3. Top salad with sliced chicken. 4. Serve with whole grain roll.","ingredients":[{"item":"Chicken breast","qty":"150g"},{"item":"Mixed greens","qty":"2 cups"},{"item":"Olive oil","qty":"2 tbsp"},{"item":"Whole grain roll","qty":"1"}],"estimated_cost":4.2,"prep_minutes":20},{"name":"Vegetable Stir Fry","time":"18:00","recipe":"1. Heat oil in wok. 2. Add vegetables and stir fry for 5 minutes. 3. Add sauce and cook for 2 minutes. 4. Serve over rice.","ingredients":[{"item":"Mixed vegetables","qty":"2 cups"},{"item":"Soy sauce","qty":"2 tbsp"},{"item":"Rice","qty":"1 cup"}],"estimated_cost":3.2,"prep_minutes":12}],"total_daily_cost":8.9},{"day":2,"meals":[{"name":"Oatmeal with Almond Butter","time":"07:30","recipe":"1. Cook oats according to package directions. 2. Stir in almond butter and sliced banana. 3. Serve warm.","ingredients":[{"item":"Oats","qty":"1/2 cup"},{"item":"Almond butter","qty":"2 tbsp"},{"item":"Banana","qty":"1"}],"estimated_cost":1.8,"prep_minutes":10},{"name":"Turkey and Avocado Wrap","time":"12:45","recipe":"1. Spread hummus on tortilla. 2. Add turkey, avocado, lettuce and tomato. 3. Roll tightly and cut in half.","ingredients":[{"item":"Turkey slices","qty":"4 oz"},{"item":"Avocado","qty":"1/2"},{"item":"Whole wheat tortilla","qty":"1"},{"item":"Hummus","qty":"2 tbsp"}],"estimated_cost":3.8,"prep_minutes":8},{"name":"Baked Salmon with Roasted Vegetables","time":"18:30","recipe":"1. Preheat oven to 400°F. 2. Season salmon with herbs. 3. Toss vegetables with oil. 4. Bake both for 15 minutes.","ingredients":[{"item":"Salmon fillet","qty":"6 oz"},{"item":"Mixed vegetables","qty":"2 cups"},{"item":"Herbs","qty":"1 tbsp"}],"estimated_cost":6.5,"prep_minutes":20}],"total_daily_cost":12.1},{"day":3,"meals":[{"name":"Cottage Cheese with Fruit","time":"08:15","recipe":"1. Combine cottage cheese with fresh fruit. 2. Add cinnamon if desired. 3. Serve chilled.","ingredients":[{"item":"Cottage cheese","qty":"1 cup"},{"item":"Fresh berries","qty":"1/2 cup"},{"item":"Cinnamon","qty":"pinch"}],"estimated_cost":2.1,"prep_minutes":3},{"name":"Lentil Soup with Bread","time":"12:00","recipe":"1. Heat pre-made lentil soup. 2. Toast bread slices. 3. Serve soup with bread on the side.","ingredients":[{"item":"Lentil soup","qty":"2 cups"},{"item":"Whole grain bread","qty":"2 slices"}],"estimated_cost":2.9,"prep_minutes":5},{"name":"Beef and Vegetable Skillet","time":"19:00","recipe":"1. Brown ground beef in large skillet. 2. Add vegetables and seasonings. 3. Cook until vegetables are tender. 4. Serve with quinoa.","ingredients":[{"item":"Ground beef","qty":"4 oz"},{"item":"Mixed vegetables","qty":"1.5 cups"},{"item":"Quinoa","qty":"3/4 cup"}],"estimated_cost":5.8,"prep_minutes":22}],"total_daily_cost":10.8},{"day":4,"meals":[{"name":"Cottage Cheese Bowl","time":"08:00","recipe":"1. Combine cottage cheese with sliced peaches. 2. Sprinkle with chopped nuts. 3. Serve chilled.","ingredients":[{"item":"Cottage cheese","qty":"1 cup"},{"item":"Peaches","qty":"1"},{"item":"Mixed nuts","qty":"2 tbsp"}],"estimated_cost":2.3,"prep_minutes":5},{"name":"Mediterranean Quinoa Bowl","time":"12:30","recipe":"1. Prepare quinoa according to package directions. 2. Add chopped cucumber, tomatoes, olives, and feta. 3. Dress with olive oil and lemon juice.","ingredients":[{"item":"Quinoa","qty":"1 cup"},{"item":"Cucumber","qty":"1/2"},{"item":"Cherry tomatoes","qty":"1 cup"},{"item":"Feta cheese","qty":"2 oz"}],"estimated_cost":4.1,"prep_minutes":20},{"name":"Slow Cooker Chicken Tacos","time":"18:00","recipe":"1. Serve pre-cooked shredded chicken with taco shells. 2. Add lettuce, cheese, salsa. 3. Serve with lime wedges.","ingredients":[{"item":"Shredded chicken","qty":"6 oz"},{"item":"Taco shells","qty":"6"},{"item":"Lettuce","qty":"1 cup"},{"item":"Salsa","qty":"1/4 cup"}],"estimated_cost":4.7,"prep_minutes":10}],"total_daily_cost":11.1},{"day":5,"meals":[{"name":"Avocado Toast with Egg","time":"08:30","recipe":"1. Toast bread slice. 2. Mash half avocado and spread on toast. 3. Top with sliced tomato and fried egg. 4. Season with salt and pepper.","ingredients":[{"item":"Whole grain bread","qty":"1 slice"},{"item":"Avocado","qty":"1/2"},{"item":"Egg","qty":"1"},{"item":"Tomato","qty":"1/4"}],"estimated_cost":2.2,"prep_minutes":12},{"name":"Vietnamese Banh Mi","time":"12:15","recipe":"1. Slice baguette and toast lightly. 2. Layer with pork, pickled vegetables, cilantro, and mayo. 3. Cut in half and serve.","ingredients":[{"item":"Banh mi baguette","qty":"1/2"},{"item":"Pork slices","qty":"3 oz"},{"item":"Pickled vegetables","qty":"1/4 cup"},{"item":"Cilantro","qty":"handful"}],"estimated_cost":4.5,"prep_minutes":10},{"name":"Beef Stir Fry with Rice","time":"18:45","recipe":"1. Stir-fry beef strips with mixed vegetables. 2. Add sauce and cook for 2 minutes. 3. Serve over cooked rice.","ingredients":[{"item":"Beef strips","qty":"5 oz"},{"item":"Mixed vegetables","qty":"1.5 cups"},{"item":"Soy sauce","qty":"2 tbsp"},{"item":"Rice","qty":"1 cup"}],"estimated_cost":5.9,"prep_minutes":18}],"total_daily_cost":12.6},{"day":6,"meals":[{"name":"Smoothie Bowl","time":"08:00","recipe":"1. Blend frozen fruits with yogurt. 2. Pour into bowl. 3. Top with granola and seeds. 4. Serve immediately.","ingredients":[{"item":"Frozen mixed berries","qty":"1 cup"},{"item":"Greek yogurt","qty":"1/2 cup"},{"item":"Granola","qty":"2 tbsp"},{"item":"Chia seeds","qty":"1 tbsp"}],"estimated_cost":3.1,"prep_minutes":8},{"name":"Tuna & White Bean Salad","time":"12:45","recipe":"1. Mix drained tuna with white beans and vegetables. 2. Dress with olive oil and vinegar. 3. Serve over mixed greens.","ingredients":[{"item":"Canned tuna","qty":"1 can"},{"item":"White beans","qty":"1/2 cup"},{"item":"Mixed greens","qty":"2 cups"},{"item":"Cherry tomatoes","qty":"1/2 cup"}],"estimated_cost":3.7,"prep_minutes":10},{"name":"One Pan Sausage & Vegetables","time":"18:30","recipe":"1. Slice sausages and vegetables. 2. Toss with oil and roast at 400°F for 25 minutes. 3. Serve with crusty bread.","ingredients":[{"item":"Sausages","qty":"2"},{"item":"Mixed vegetables","qty":"2 cups"},{"item":"Crusty bread","qty":"2 slices"}],"estimated_cost":5.3,"prep_minutes":30}],"total_daily_cost":12.1},{"day":7,"meals":[{"name":"Pancakes with Fruit","time":"09:00","recipe":"1. Prepare pancake batter according to package. 2. Cook on griddle. 3. Serve with fresh berries and syrup.","ingredients":[{"item":"Pancake mix","qty":"2 servings"},{"item":"Fresh berries","qty":"1/2 cup"},{"item":"Maple syrup","qty":"2 tbsp"}],"estimated_cost":2.8,"prep_minutes":15},{"name":"Leftover Buddha Bowl","time":"13:00","recipe":"1. Combine leftover grains, proteins, and vegetables. 2. Add dressing of choice. 3. Serve cold or at room temperature.","ingredients":[{"item":"Leftover quinoa","qty":"1 cup"},{"item":"Leftover chicken","qty":"3 oz"},{"item":"Mixed vegetables","qty":"1 cup"},{"item":"Dressing","qty":"2 tbsp"}],"estimated_cost":1.5,"prep_minutes":5},{"name":"Pasta Primavera","time":"19:00","recipe":"1. Cook pasta according to package directions. 2. Sauté vegetables, add to pasta. 3. Toss with olive oil and parmesan.","ingredients":[{"item":"Pasta","qty":"2 oz"},{"item":"Mixed vegetables","qty":"1.5 cups"},{"item":"Parmesan cheese","qty":"1/4 cup"}],"estimated_cost":3.6,"prep_minutes":20}],"total_daily_cost":7.9}],"currency":"USD","shopping_list":[{"item":"Greek yogurt","qty":"1 cup","estimated_cost":1.5},{"item":"Mixed berries","qty":"1/2 cup","estimated_cost":2.0},{"item":"Chicken breast","qty":"150g","estimated_cost":3.5},{"item":"Oats","qty":"1/2 cup","estimated_cost":1.2},{"item":"Almond butter","qty":"2 tbsp","estimated_cost":1.8},{"item":"Salmon fillet","qty":"6 oz","estimated_cost":5.2},{"item":"Quinoa","qty":"3/4 cup","estimated_cost":2.1}],"weekly_total":65.1,"notes":"7-day plan example"}
"""

        return "You are a strict JSON generator. RETURN ONLY VALID JSON (no markdown, no commentary, no explanations) in exactly this format: { \"plan\": [DayPlan], \"currency\": string, \"shopping_list\": [ShoppingItem], \"weekly_total\": number, \"notes\": string }." +
            "\nGenerate MEALS FOR A COMPLETE 7 DAY WEEK: You MUST include day numbers 1 through 7, with exactly \(mealsPerDay) unique meals for each day." +
            "\nEach DayPlan must have: day (1..7 - critical: all 7 days required), meals (array of exactly \(mealsPerDay) unique Meals), shopping_days (optional), shopping_list (optional), total_daily_cost (number)." +
            "\nEach Meal must include: name, time (HH:MM), recipe (numbered step-by-step instructions, mention if leftovers are reused), ingredients (array of {item, qty}), estimated_cost (number), prep_minutes (int)." +
            "\nCRITICAL: Create varied, specific, and appealing meals that are not generic (avoid basic meals like 'rice and beans', 'pasta', 'sandwich', etc.). Use specific ingredients and preparation methods. Do not repeat the same recipes across days. Include diverse cuisines and cooking methods." +
            "\nCRITICAL: Include a root aggregated shopping_list with every ingredient required and a weekly_total equal to the sum of daily totals (verify math carefully)." +
            "\n\(budgetText)\nUse the example format as your structural reference (showing 7 days with \(mealsPerDay) meals each), but create unique meals:\n\(example)\nReturn ONLY the complete 7-day week plan as valid JSON with no additional text."
    }

    private func buildDayBatchPrompt(for days: [Int]) -> String {
        let daysList = days.map(String.init).joined(separator: ", ")
        let budgetText = (Double(budgetPerWeek) != nil) ? "Ensure the daily meals cost does not exceed approximately $\(Double(budgetPerWeek)! / 7) per day." : ""

        let example = """
{"plan":[{"day":\(days.first!),"meals":[{"name":"Greek Yogurt with Berries and Honey","time":"08:00","recipe":"1. Combine 1 cup greek yogurt with 1/2 cup mixed berries. 2. Drizzle with 1 tbsp honey. 3. Serve immediately.","ingredients":[{"item":"Greek yogurt","qty":"1 cup"},{"item":"Mixed berries","qty":"1/2 cup"},{"item":"Honey","qty":"1 tbsp"}],"estimated_cost":1.5,"prep_minutes":5},{"name":"Grilled Chicken Salad","time":"12:30","recipe":"1. Grill 150g chicken breast seasoned with salt and pepper. 2. Toss mixed greens with olive oil and vinegar. 3. Top salad with sliced chicken. 4. Serve with whole grain roll.","ingredients":[{"item":"Chicken breast","qty":"150g"},{"item":"Mixed greens","qty":"2 cups"},{"item":"Olive oil","qty":"2 tbsp"},{"item":"Whole grain roll","qty":"1"}],"estimated_cost":4.2,"prep_minutes":20},{"name":"Vegetable Stir Fry","time":"18:00","recipe":"1. Heat oil in wok. 2. Add vegetables and stir fry for 5 minutes. 3. Add sauce and cook for 2 minutes. 4. Serve over rice.","ingredients":[{"item":"Mixed vegetables","qty":"2 cups"},{"item":"Soy sauce","qty":"2 tbsp"},{"item":"Rice","qty":"1 cup"}],"estimated_cost":3.2,"prep_minutes":12}],"total_daily_cost":8.9}],"currency":"USD","notes":"Single day example"}
"""

        return "You are a strict JSON generator. RETURN ONLY VALID JSON (no markdown, no commentary, no explanations) in exactly this format: { \"plan\": [DayPlan], \"currency\": string, \"shopping_list\": [ShoppingItem], \"weekly_total\": number, \"notes\": string }." +
            "\nGenerate meals for THESE SPECIFIC days only: \(daysList). Each day must have exactly \(mealsPerDay) unique meals." +
            "\nEach DayPlan must have: day (must be one of: \(daysList)), meals (array of exactly \(mealsPerDay) unique Meals), shopping_days (optional), shopping_list (optional), total_daily_cost (number)." +
            "\nEach Meal must include: name, time (HH:MM), recipe (numbered step-by-step instructions, mention if leftovers are reused), ingredients (array of {item, qty}), estimated_cost (number), prep_minutes (int)." +
            "\nCRITICAL: Create varied, specific, and appealing meals that are not generic (avoid basic meals like 'rice and beans', 'pasta', 'sandwich', etc.). Use specific ingredients and preparation methods. Do not repeat the same recipes across days. Include diverse cuisines and cooking methods." +
            "\n\(budgetText)\nUse the example format as your structural reference:\n\(example)\nReturn ONLY the meals for days \(daysList) as valid JSON with no additional text."
    }

    private func buildSingleDayPrompt(for day: Int) -> String {
        let budgetText = (Double(budgetPerWeek) != nil) ? "Ensure the daily meals cost does not exceed approximately $\(Double(budgetPerWeek)! / 7) per day." : ""

        let example = """
{"plan":[{"day":\(day),"meals":[{"name":"Greek Yogurt with Berries and Honey","time":"08:00","recipe":"1. Combine 1 cup greek yogurt with 1/2 cup mixed berries. 2. Drizzle with 1 tbsp honey. 3. Serve immediately.","ingredients":[{"item":"Greek yogurt","qty":"1 cup"},{"item":"Mixed berries","qty":"1/2 cup"},{"item":"Honey","qty":"1 tbsp"}],"estimated_cost":1.5,"prep_minutes":5},{"name":"Grilled Chicken Salad","time":"12:30","recipe":"1. Grill 150g chicken breast seasoned with salt and pepper. 2. Toss mixed greens with olive oil and vinegar. 3. Top salad with sliced chicken. 4. Serve with whole grain roll.","ingredients":[{"item":"Chicken breast","qty":"150g"},{"item":"Mixed greens","qty":"2 cups"},{"item":"Olive oil","qty":"2 tbsp"},{"item":"Whole grain roll","qty":"1"}],"estimated_cost":4.2,"prep_minutes":20},{"name":"Vegetable Stir Fry","time":"18:00","recipe":"1. Heat oil in wok. 2. Add vegetables and stir fry for 5 minutes. 3. Add sauce and cook for 2 minutes. 4. Serve over rice.","ingredients":[{"item":"Mixed vegetables","qty":"2 cups"},{"item":"Soy sauce","qty":"2 tbsp"},{"item":"Rice","qty":"1 cup"}],"estimated_cost":3.2,"prep_minutes":12}],"total_daily_cost":8.9}],"currency":"USD","notes":"Single day example"}
"""

        return "You are a strict JSON generator. RETURN ONLY VALID JSON (no markdown, no commentary, no explanations) in exactly this format: { \"plan\": [DayPlan], \"currency\": string, \"shopping_list\": [ShoppingItem], \"weekly_total\": number, \"notes\": string }." +
            "\nGenerate meals for day \(day) only. This day must have exactly \(mealsPerDay) unique meals." +
            "\nEach DayPlan must have: day (\(day) - critical: only day \(day) should be in response), meals (array of exactly \(mealsPerDay) unique Meals), shopping_days (optional), shopping_list (optional), total_daily_cost (number)." +
            "\nEach Meal must include: name, time (HH:MM), recipe (numbered step-by-step instructions, mention if leftovers are reused), ingredients (array of {item, qty}), estimated_cost (number), prep_minutes (int)." +
            "\nCRITICAL: Create varied, specific, and appealing meals that are not generic (avoid basic meals like 'rice and beans', 'pasta', 'sandwich', etc.). Use specific ingredients and preparation methods." +
            "\n\(budgetText)\nUse the example format as your structural reference:\n\(example)\nReturn ONLY the meals for day \(day) as valid JSON with no additional text."
    }

    // Robust generic decoder: tries direct, fenced, and brace-balanced substrings
    private func tryDecode<T: Decodable>(_ type: T.Type, from raw: String) -> T? {
        let decoder = JSONDecoder()
        if let data = raw.data(using: .utf8), let obj = try? decoder.decode(T.self, from: data) { return obj }

        var cleaned = raw.replacingOccurrences(of: "```json", with: "")
        cleaned = cleaned.replacingOccurrences(of: "```", with: "")
        cleaned = cleaned.trimmingCharacters(in: .whitespacesAndNewlines)
        if let data = cleaned.data(using: .utf8), let obj = try? decoder.decode(T.self, from: data) { return obj }

        var starts: [String.Index] = []
        var idx = cleaned.startIndex
        while idx < cleaned.endIndex {
            if cleaned[idx] == "{" { starts.append(idx) }
            idx = cleaned.index(after: idx)
        }

        for start in starts {
            var depth = 0
            var j = start
            while j < cleaned.endIndex {
                let ch = cleaned[j]
                if ch == "{" { depth += 1 }
                else if ch == "}" {
                    depth -= 1
                    if depth == 0 {
                        let candidate = String(cleaned[start...j])
                        if let data = candidate.data(using: .utf8), let obj = try? decoder.decode(T.self, from: data) { return obj }
                    }
                }
                j = cleaned.index(after: j)
            }
        }
        return nil
    }

    // Flexible parsing that also maps loosely-shaped JSON into WeekPlan when needed
    private func parseWeekPlanFlexible(_ raw: String) -> WeekPlan? {
        if let strict = tryDecode(WeekPlan.self, from: raw) { return strict }

        var cleaned = raw.replacingOccurrences(of: "```json", with: "").replacingOccurrences(of: "```", with: "").trimmingCharacters(in: .whitespacesAndNewlines)

        var starts: [String.Index] = []
        var idx = cleaned.startIndex
        while idx < cleaned.endIndex {
            if cleaned[idx] == "{" { starts.append(idx) }
            idx = cleaned.index(after: idx)
        }

        let decoder = JSONDecoder()
        for start in starts {
            var depth = 0
            var j = start
            while j < cleaned.endIndex {
                let ch = cleaned[j]
                if ch == "{" { depth += 1 }
                else if ch == "}" {
                    depth -= 1
                    if depth == 0 {
                        let candidate = String(cleaned[start...j])
                        if let data = candidate.data(using: .utf8) {
                            if let jsonObj = try? JSONSerialization.jsonObject(with: data, options: []) as? [String: Any] {
                                if let mapped = mapJSONToWeekPlan(jsonObj) { return mapped }
                            }
                            if let obj = try? decoder.decode(WeekPlan.self, from: data) { return obj }
                        }
                    }
                }
                j = cleaned.index(after: j)
            }
        }
        return nil
    }

    // Heuristic mapper from JSON dictionary to WeekPlan
    private func mapJSONToWeekPlan(_ obj: [String: Any]) -> WeekPlan? {
        guard let planAny = obj["plan"] as? [Any] else { return nil }
        var days: [DayPlan] = []
        for (i, dayAny) in planAny.enumerated() {
            guard let dayDict = dayAny as? [String: Any] else { continue }
            let dayNumber = (dayDict["day"] as? Int) ?? (i + 1)
            var meals: [Meal] = []
            if let mealsAny = dayDict["meals"] as? [Any] {
                for mealAny in mealsAny { if let m = mapJSONToMeal(mealAny) { meals.append(m) } }
            }
            days.append(DayPlan(day: dayNumber, meals: meals, shopping_days: nil, shopping_list: nil, total_daily_cost: nil))
        }
        let currency = obj["currency"] as? String
        var rootShopping: [ShoppingItem]? = nil
        if let shoppingAny = obj["shopping_list"] as? [Any] {
            var arr: [ShoppingItem] = []
            for s in shoppingAny {
                if let sd = s as? [String: Any], let item = sd["item"] as? String {
                    let qty = sd["qty"] as? String
                    let costVal = sd["estimated_cost"] as? Double ?? (sd["estimatedCost"] as? Double)
                    arr.append(ShoppingItem(item: item, qty: qty, estimated_cost: LossyDouble(costVal)))
                }
            }
            if !arr.isEmpty { rootShopping = arr }
        }
        var weeklyTotal: LossyDouble? = nil
        if let w = obj["weekly_total"] as? Double { weeklyTotal = LossyDouble(w) }
        else if let wstr = obj["weekly_total"] as? String, let wd = Double(wstr.replacingOccurrences(of: "$", with: "")) { weeklyTotal = LossyDouble(wd) }
        let notes = obj["notes"] as? String
        return WeekPlan(plan: days, currency: currency, notes: notes, shopping_list: rootShopping, weekly_total: weeklyTotal)
    }

    private func mapJSONToMeal(_ any: Any) -> Meal? {
        if let m = any as? [String: Any] {
            let name = (m["name"] as? String) ?? (m["title"] as? String) ?? "Meal"
            let time = (m["time"] as? String) ?? (m["when"] as? String)
            let recipe = (m["recipe"] as? String) ?? (m["instructions"] as? String)
            var ingredients: [Ingredient]? = nil
            if let ings = m["ingredients"] as? [Any] {
                var arr: [Ingredient] = []
                for ing in ings {
                    if let id = ing as? [String: Any], let item = id["item"] as? String {
                        let qty = id["qty"] as? String ?? id["quantity"] as? String
                        arr.append(Ingredient(item: item, qty: qty))
                    } else if let istr = ing as? String { arr.append(Ingredient(item: istr, qty: nil)) }
                }
                if !arr.isEmpty { ingredients = arr }
            }
            var cost: LossyDouble? = nil
            if let c = m["estimated_cost"] as? Double { cost = LossyDouble(c) }
            else if let cs = m["estimated_cost"] as? String, let cd = Double(cs.replacingOccurrences(of: "$", with: "")) { cost = LossyDouble(cd) }
            let prep = m["prep_minutes"] as? Int ?? (m["prep_minutes"] as? Double).flatMap { Int($0) }
            return Meal(name: name, time: time, recipe: recipe, ingredients: ingredients, estimated_cost: cost, prep_minutes: prep)
        }
        return nil
    }

    // Aggregate ingredients from all meals into a root shopping list (simple merge)
    private func aggregateShoppingFromMeals(_ week: WeekPlan) -> [ShoppingItem] {
        var map: [String: (qtys: [String], cost: Double?)] = [:]
        var existing: [String: Double] = [:]
        if let root = week.shopping_list { for item in root { if let c = item.estimatedCostValue { existing[item.item] = c } } }
        for day in week.plan {
            if let dayList = day.shopping_list { for it in dayList { if let c = it.estimatedCostValue { existing[it.item] = c } } }
            for meal in day.meals {
                if let ings = meal.ingredients {
                    for ing in ings {
                        let key = ing.item.trimmingCharacters(in: .whitespacesAndNewlines)
                        var ent = map[key] ?? (qtys: [], cost: existing[key])
                        if let q = ing.qty { ent.qtys.append(q) }
                        map[key] = ent
                    }
                }
            }
        }
        return map.map { key, val in
            let qty = val.qtys.isEmpty ? nil : val.qtys.joined(separator: " + ")
            return ShoppingItem(item: key, qty: qty, estimated_cost: LossyDouble(val.cost))
        }
    }

    // Diversify meals using AI when repetition is high; returns original week if diversification fails
    private func diversifyMealsIfNeeded(_ week: WeekPlan) async -> WeekPlan {
        var counts: [String: Int] = [:]
        var total = 0
        for d in week.plan { for m in d.meals { total += 1; let key = (m.name + "|" + (m.recipe ?? "")).lowercased(); counts[key, default: 0] += 1 } }
        guard total > 0 else { return week }
        let maxCount = counts.values.max() ?? 0
        if Double(maxCount) / Double(total) <= 0.5 { return week }

        do {
            let encoder = JSONEncoder(); encoder.outputFormatting = []
            let data = try encoder.encode(week); guard let weekJson = String(data: data, encoding: .utf8) else { return week }
            let prompt = "The following week plan (JSON) contains many repeated meals. Return ONLY valid JSON following the app schema with MEALS FOR A FULL 7 DAY WEEK: day numbers must be 1 through 7, with exactly \(mealsPerDay) varied, specific, and appealing meals per day (avoid generic meals like 'rice and beans', 'pasta', 'sandwich', etc.). Include numbered step-by-step recipes, full ingredient lists, and an aggregated shopping_list and weekly_total. Diversify meals across the week while keeping costs low and reusing bulk-cooked components where sensible. Do not add commentary. Here is the current plan:\n\n\(weekJson)"
            let raw = await aiService.getAIResponse(prompt: prompt)
            await MainActor.run { responseText = raw }
            if let decoded = tryDecode(WeekPlan.self, from: raw) { var d = decoded; d = ensureSevenDays(d); if d.plan.allSatisfy({ $0.meals.count == mealsPerDay }) { return d } }
        } catch {
            print("[SettingsView] Diversify error: \(error)")
        }
        return week
    }

    // Ask AI to expand a partial week into a full week meeting mealsPerDay — AI-only expansion; no local dummy fills
    private func attemptExpandMeals(_ week: WeekPlan) async -> WeekPlan? {
        do {
            let encoder = JSONEncoder(); encoder.outputFormatting = []
            let data = try encoder.encode(week); guard let weekJson = String(data: data, encoding: .utf8) else { return nil }
            let expansionPrompt = "You are given a week's meal plan (JSON). Some days have fewer than \(mealsPerDay) meals and some meals are missing details. Return ONLY valid JSON matching the app schema with MEALS FOR A FULL 7 DAY WEEK: day numbers must be 1 through 7, with exactly \(mealsPerDay) varied, specific, and appealing meals per day (avoid generic meals like 'rice and beans', 'pasta', 'sandwich', etc.). Include numbered step-by-step recipes, full ingredient lists, estimated_cost, and prep_minutes. Aggregate a root shopping_list and weekly_total. No commentary. Here is the current plan:\n\n\(weekJson)"

            // Prefer using the AIService helper that can save decoded plans directly into PlanStore
            let raw = await aiService.getAIWeekPlan(prompt: expansionPrompt, saveTo: planStore)
            await MainActor.run { responseText = raw }

            if let expanded = tryDecode(WeekPlan.self, from: raw) {
                var e = expanded
                e = ensureSevenDays(e)
                if e.plan.allSatisfy({ $0.meals.count == mealsPerDay }) {
                    return e
                }
            }
        } catch {
            print("[SettingsView] attemptExpandMeals failed: \(error)")
        }

        // If AI couldn't expand, do not inject local dummy values — return nil so caller can choose to keep the original AI-decoded plan.
        return nil
    }

    // Fill missing ingredients/recipes per meal using AI, but do NOT fall back to local canned rice-and-beans; instead leave missing fields and report warnings
    private func fillMissingIngredients(_ week: WeekPlan) async -> WeekPlan {
        var copy = week
        var missingNotes: [String] = []
        for (dayIndex, _) in copy.plan.enumerated() {
            for mealIndex in 0..<copy.plan[dayIndex].meals.count {
                var meal = copy.plan[dayIndex].meals[mealIndex]
                let needsIngredients = (meal.ingredients == nil) || (meal.ingredients?.isEmpty ?? true)
                let needsRecipe = (meal.recipe == nil) || (meal.recipe?.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ?? true)
                if needsIngredients || needsRecipe {
                    let mealPrompt = "Given this meal name, return ONLY valid JSON with keys { \"ingredients\": [{\"item\": string, \"qty\": string}], \"recipe\": string (numbered step-by-step instructions), \"estimated_cost\": number, \"prep_minutes\": int }. Meal name: \"\(meal.name)\". Provide specific and varied ingredients and detailed recipe steps. Avoid basic ingredients like 'rice and beans'. No commentary."
                    let raw = await aiService.getAIResponse(prompt: mealPrompt)
                    await MainActor.run { responseText = raw }
                    struct MealPatch: Codable { var ingredients: [Ingredient]?; var recipe: String?; var estimated_cost: LossyDouble?; var prep_minutes: Int? }
                    if let patch = tryDecode(MealPatch.self, from: raw) {
                        if let ingreds = patch.ingredients { meal.ingredients = ingreds }
                        if let r = patch.recipe { meal.recipe = r }
                        if let cost = patch.estimated_cost { meal.estimated_cost = cost }
                        if let prep = patch.prep_minutes { meal.prep_minutes = prep }
                        copy.plan[dayIndex].meals[mealIndex] = meal
                    } else {
                        // AI failed to provide a clean patch — leave meal as-is and record a warning so user can inspect raw response
                        missingNotes.append("Day \(copy.plan[dayIndex].day) - \(meal.name) is missing ingredients or recipe")
                    }
                }
            }
        }
        if !missingNotes.isEmpty {
            let note = missingNotes.joined(separator: "; ")
            await MainActor.run { parseWarning = "Some meals are incomplete: \(note)" }
        }
        return copy
    }

    private func extractJSON(from text: String) throws -> String {
        guard let start = text.firstIndex(of: "{"), let end = text.lastIndex(of: "}") else { throw NSError(domain: "SettingsView", code: 1, userInfo: [NSLocalizedDescriptionKey: "No JSON object found"]) }
        return String(text[start...end])
    }

    private func ensureSevenDays(_ week: WeekPlan) -> WeekPlan {
        var w = week
        if w.plan.count < 7 {
            for d in (w.plan.count + 1)...7 { w.plan.append(DayPlan(day: d, meals: [], shopping_days: nil, shopping_list: nil, total_daily_cost: nil)) }
        } else if w.plan.count > 7 { w.plan = Array(w.plan.prefix(7)) }
        return w
    }
}
