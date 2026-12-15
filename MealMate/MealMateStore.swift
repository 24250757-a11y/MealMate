import SwiftUI

struct Recipe: Identifiable, Hashable {
    let id: String
    let name: String
    let category: String
    let minutes: Int
    let difficulty: String
    let description: String
    let symbol: String
    let tint: Color
    let ingredients: [String]
    let steps: [String]
    static func == (lhs: Recipe, rhs: Recipe) -> Bool { lhs.id == rhs.id }
    func hash(into hasher: inout Hasher) { hasher.combine(id) }
}

struct ShoppingItem: Identifiable, Codable {
    var id: UUID = UUID()
    var name: String
    var isChecked = false
}

@MainActor
final class MealMateStore: ObservableObject {
    private let planKey = "mealmate.plan.v1"
    private let shoppingKey = "mealmate.shopping.v1"
    @Published var plannedMeals: [String: [Recipe]] = [:] { didSet { savePlan() } }
    @Published var shoppingItems: [ShoppingItem] = [] { didSet { saveShoppingItems() } }
    let days = ["Пн", "Вт", "Ср", "Чт", "Пт", "Сб", "Вс"]

    let recipes: [Recipe] = [
        Recipe(id: "avocado-toast", name: "Тост с авокадо", category: "Завтрак", minutes: 10, difficulty: "Легко", description: "Хрустящий тост с нежным авокадо, яйцом и свежей зеленью.", symbol: "leaf.fill", tint: Color(red: 0.28, green: 0.56, blue: 0.36), ingredients: ["2 ломтика цельнозернового хлеба", "1 спелое авокадо", "1 яйцо", "Лимонный сок", "Соль и перец"], steps: ["Поджарь хлеб до золотистой корочки.", "Разомни авокадо с лимонным соком, солью и перцем.", "Приготовь яйцо по вкусу и выложи на тост."]),
        Recipe(id: "chicken-bowl", name: "Боул с курицей", category: "Обед", minutes: 25, difficulty: "Средне", description: "Сытный боул с курицей, рисом и свежими овощами.", symbol: "takeoutbag.and.cup.and.straw", tint: Color(red: 0.83, green: 0.48, blue: 0.25), ingredients: ["150 г куриного филе", "100 г риса", "Огурец", "Помидоры черри", "Йогуртовый соус"], steps: ["Отвари рис до готовности.", "Обжарь куриное филе со специями.", "Нарежь овощи и собери все ингредиенты в боуле."]),
        Recipe(id: "pasta", name: "Паста с томатами", category: "Ужин", minutes: 20, difficulty: "Легко", description: "Простая паста с томатным соусом, базиликом и пармезаном.", symbol: "frying.pan", tint: Color(red: 0.78, green: 0.35, blue: 0.27), ingredients: ["200 г пасты", "2 помидора", "Чеснок", "Базилик", "Пармезан"], steps: ["Отвари пасту согласно инструкции.", "Обжарь чеснок и томаты на сковороде.", "Смешай пасту с соусом и добавь базилик и пармезан."]),
        Recipe(id: "berry-smoothie", name: "Ягодный смузи", category: "Перекус", minutes: 5, difficulty: "Легко", description: "Освежающий напиток из ягод, банана и натурального йогурта.", symbol: "cup.and.saucer.fill", tint: Color(red: 0.55, green: 0.39, blue: 0.67), ingredients: ["1 банан", "100 г ягод", "150 мл йогурта", "1 ч. л. мёда"], steps: ["Нарежь банан.", "Добавь все ингредиенты в блендер.", "Взбей до однородной консистенции."])
    ]

    init() {
        if let data = UserDefaults.standard.data(forKey: planKey),
           let savedIDs = try? JSONDecoder().decode([String: [String]].self, from: data) {
            plannedMeals = savedIDs.mapValues { ids in
                ids.compactMap { id in recipes.first(where: { $0.id == id }) }
            }
        }
        if let data = UserDefaults.standard.data(forKey: shoppingKey),
           let savedItems = try? JSONDecoder().decode([ShoppingItem].self, from: data) {
            shoppingItems = savedItems
        }
    }

    func addToPlan(_ recipe: Recipe, day: String) {
        guard days.contains(day) else { return }
        if !(plannedMeals[day] ?? []).contains(recipe) {
            plannedMeals[day, default: []].append(recipe)
        }
        for ingredient in recipe.ingredients {
            let exists = shoppingItems.contains {
                $0.name.localizedCaseInsensitiveCompare(ingredient) == .orderedSame
            }
            if !exists { shoppingItems.append(ShoppingItem(name: ingredient)) }
        }
    }

    func removeFromPlan(_ recipe: Recipe, day: String) {
        plannedMeals[day]?.removeAll { $0.id == recipe.id }
        if plannedMeals[day]?.isEmpty == true { plannedMeals.removeValue(forKey: day) }
    }

    func addShoppingItem(_ name: String) {
        let cleaned = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleaned.isEmpty else { return }
        guard !shoppingItems.contains(where: {
            $0.name.localizedCaseInsensitiveCompare(cleaned) == .orderedSame
        }) else { return }
        shoppingItems.append(ShoppingItem(name: cleaned))
    }

    func toggleShoppingItem(_ item: ShoppingItem) {
        guard let index = shoppingItems.firstIndex(where: { $0.id == item.id }) else { return }
        shoppingItems[index].isChecked.toggle()
    }

    func removeShoppingItem(_ item: ShoppingItem) {
        shoppingItems.removeAll { $0.id == item.id }
    }

    func deleteShoppingItems(at offsets: IndexSet) { shoppingItems.remove(atOffsets: offsets) }
    func removeCheckedShoppingItems() { shoppingItems.removeAll(where: \.isChecked) }

    private func savePlan() {
        let ids = plannedMeals.mapValues { $0.map(\.id) }
        guard let data = try? JSONEncoder().encode(ids) else { return }
        UserDefaults.standard.set(data, forKey: planKey)
    }

    private func saveShoppingItems() {
        guard let data = try? JSONEncoder().encode(shoppingItems) else { return }
        UserDefaults.standard.set(data, forKey: shoppingKey)
    }
}
