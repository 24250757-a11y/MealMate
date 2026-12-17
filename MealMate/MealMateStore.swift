import SwiftUI

struct Recipe: Identifiable, Hashable {
    let id: String
    let name: String
    let category: String
    let minutes: Int
    let servings: Int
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
    var sourceQuantities: [String: String] = [:]
    var isManual = false

    var normalizedName: String {
        name.trimmingCharacters(in: .whitespacesAndNewlines).localizedLowercase
    }

    var quantitySummary: String {
        sourceQuantities.values.filter { !$0.isEmpty }.sorted().joined(separator: " · ")
    }

    private enum CodingKeys: String, CodingKey {
        case id, name, isChecked, sourceQuantities, isManual
    }

    init(
        id: UUID = UUID(),
        name: String,
        isChecked: Bool = false,
        sourceQuantities: [String: String] = [:],
        isManual: Bool = false
    ) {
        self.id = id
        self.name = name
        self.isChecked = isChecked
        self.sourceQuantities = sourceQuantities
        self.isManual = isManual
    }

    init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        id = try values.decodeIfPresent(UUID.self, forKey: .id) ?? UUID()
        name = try values.decode(String.self, forKey: .name)
        isChecked = try values.decodeIfPresent(Bool.self, forKey: .isChecked) ?? false
        sourceQuantities = try values.decodeIfPresent([String: String].self, forKey: .sourceQuantities) ?? [:]
        // Older saved shopping entries have no source metadata; preserve them as manual items.
        isManual = try values.decodeIfPresent(Bool.self, forKey: .isManual) ?? true
    }
}

@MainActor
final class MealMateStore: ObservableObject {
    private let planKey = "mealmate.plan.v1"
    private let shoppingKey = "mealmate.shopping.v1"
    private let defaults: UserDefaults

    @Published var plannedMeals: [String: [Recipe]] = [:] { didSet { savePlan() } }
    @Published var shoppingItems: [ShoppingItem] = [] { didSet { saveShoppingItems() } }

    let days = ["Пн", "Вт", "Ср", "Чт", "Пт", "Сб", "Вс"]

    // The native catalogue mirrors the eight recipes in the clickable prototype.
    let recipes: [Recipe] = [
        Recipe(
            id: "avocado-toast", name: "Боул с авокадо и яйцом", category: "Завтрак",
            minutes: 15, servings: 1,
            description: "Сытный и яркий завтрак с кремовым авокадо, яйцом и свежими овощами.",
            symbol: "leaf.fill", tint: Color(red: 0.28, green: 0.56, blue: 0.36),
            ingredients: ["Авокадо — 1/2 шт.", "Яйцо — 2 шт.", "Помидоры черри — 6 шт.", "Шпинат — горсть", "Хлеб цельнозерновой — 1 ломтик"],
            steps: ["Отвари яйца до желаемой степени готовности.", "Нарежь авокадо и помидоры, промой шпинат.", "Выложи всё в миску, добавь тост и приправь."]
        ),
        Recipe(
            id: "oatmeal-berries", name: "Овсянка с ягодами", category: "Завтрак",
            minutes: 10, servings: 1,
            description: "Нежная овсяная каша с сезонными ягодами и орехами.",
            symbol: "sun.max.fill", tint: Color(red: 0.78, green: 0.56, blue: 0.29),
            ingredients: ["Овсяные хлопья — 50 г", "Молоко — 180 мл", "Ягоды — 70 г", "Грецкие орехи — 15 г", "Мёд — 1 ч. л."],
            steps: ["Доведи молоко до кипения.", "Добавь хлопья и вари 5–7 минут, помешивая.", "Подавай с ягодами, орехами и мёдом."]
        ),
        Recipe(
            id: "cottage-cheese-toast", name: "Тост с творожным сыром", category: "Завтрак",
            minutes: 8, servings: 1,
            description: "Хрустящий тост с нежным сыром, огурцом и зеленью.",
            symbol: "fork.knife", tint: Color(red: 0.78, green: 0.57, blue: 0.34),
            ingredients: ["Хлеб — 2 ломтика", "Творожный сыр — 40 г", "Огурец — 1/2 шт.", "Укроп — несколько веточек"],
            steps: ["Подрумянь хлеб в тостере.", "Намажь творожный сыр.", "Добавь тонкие ломтики огурца и зелень."]
        ),
        Recipe(
            id: "pasta", name: "Паста с томатами", category: "Обед",
            minutes: 25, servings: 2,
            description: "Паста с сочными томатами, базиликом и лёгким соусом.",
            symbol: "frying.pan", tint: Color(red: 0.78, green: 0.35, blue: 0.27),
            ingredients: ["Паста — 160 г", "Томаты — 200 г", "Чеснок — 2 зубчика", "Базилик — несколько листьев", "Оливковое масло — 1 ст. л."],
            steps: ["Отвари пасту до состояния al dente.", "Обжарь чеснок, добавь томаты и туши 7 минут.", "Смешай пасту с соусом, добавь базилик."]
        ),
        Recipe(
            id: "chicken-bowl", name: "Боул с курицей", category: "Обед",
            minutes: 30, servings: 2,
            description: "Сбалансированный боул с курицей, рисом и свежими овощами.",
            symbol: "takeoutbag.and.cup.and.straw", tint: Color(red: 0.83, green: 0.48, blue: 0.25),
            ingredients: ["Куриное филе — 250 г", "Рис — 120 г", "Огурец — 1 шт.", "Морковь — 1 шт.", "Йогурт натуральный — 50 г"],
            steps: ["Отвари рис.", "Приготовь курицу на сковороде до готовности.", "Нарежь овощи, собери боул и добавь йогуртовый соус."]
        ),
        Recipe(
            id: "vegetable-soup", name: "Овощной суп", category: "Обед",
            minutes: 35, servings: 3,
            description: "Лёгкий домашний суп с овощами и ароматной зеленью.",
            symbol: "carrot", tint: Color(red: 0.42, green: 0.61, blue: 0.38),
            ingredients: ["Картофель — 2 шт.", "Морковь — 1 шт.", "Кабачок — 1/2 шт.", "Лук — 1 шт.", "Зелень — по вкусу"],
            steps: ["Нарежь овощи небольшими кубиками.", "Добавь в кипящую воду картофель и морковь.", "Через 10 минут добавь остальные овощи и вари до готовности."]
        ),
        Recipe(
            id: "salmon-vegetables", name: "Лосось с овощами", category: "Ужин",
            minutes: 25, servings: 2,
            description: "Запечённый лосось с овощами — простой ужин без лишних хлопот.",
            symbol: "fish", tint: Color(red: 0.82, green: 0.48, blue: 0.34),
            ingredients: ["Филе лосося — 250 г", "Брокколи — 150 г", "Лимон — 1/2 шт.", "Оливковое масло — 1 ст. л.", "Укроп — по вкусу"],
            steps: ["Разогрей духовку до 190 °C.", "Выложи рыбу и брокколи в форму, сбрызни маслом и лимоном.", "Запекай 15–18 минут до готовности."]
        ),
        Recipe(
            id: "warm-vegetable-salad", name: "Тёплый салат с овощами", category: "Ужин",
            minutes: 20, servings: 2,
            description: "Тёплый салат с запечёнными овощами и зеленью.",
            symbol: "leaf", tint: Color(red: 0.48, green: 0.62, blue: 0.37),
            ingredients: ["Баклажан — 1 шт.", "Перец — 1 шт.", "Томаты — 2 шт.", "Руккола — горсть", "Фета — 50 г"],
            steps: ["Нарежь овощи и запеки 15 минут при 200 °C.", "Выложи на подушку из рукколы.", "Добавь фету и заправь оливковым маслом."]
        )
    ]

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        if let data = defaults.data(forKey: planKey),
           let savedIDs = try? JSONDecoder().decode([String: [String]].self, from: data) {
            plannedMeals = savedIDs.mapValues { ids in
                ids.compactMap { id in recipes.first(where: { $0.id == id }) }
            }
        }
        if let data = defaults.data(forKey: shoppingKey),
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
            let parts = ingredient.components(separatedBy: " — ")
            let ingredientName = parts.first?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ingredient
            let quantity = parts.dropFirst().joined(separator: " — ")
            if let index = shoppingItems.firstIndex(where: { $0.normalizedName == ingredientName.localizedLowercase }) {
                shoppingItems[index].sourceQuantities[recipe.id] = quantity
            } else {
                shoppingItems.append(
                    ShoppingItem(name: ingredientName, sourceQuantities: [recipe.id: quantity])
                )
            }
        }
    }

    func removeFromPlan(_ recipe: Recipe, day: String) {
        plannedMeals[day]?.removeAll { $0.id == recipe.id }
        if plannedMeals[day]?.isEmpty == true { plannedMeals.removeValue(forKey: day) }

        let recipeStillPlanned = plannedMeals.values.contains { meals in
            meals.contains { $0.id == recipe.id }
        }
        guard !recipeStillPlanned else { return }

        for index in shoppingItems.indices {
            shoppingItems[index].sourceQuantities.removeValue(forKey: recipe.id)
        }
        shoppingItems.removeAll { $0.sourceQuantities.isEmpty && !$0.isManual }
    }

    func addShoppingItem(_ name: String) {
        let cleaned = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleaned.isEmpty else { return }
        if let index = shoppingItems.firstIndex(where: { $0.normalizedName == cleaned.localizedLowercase }) {
            shoppingItems[index].isManual = true
            return
        }
        shoppingItems.append(ShoppingItem(name: cleaned, isManual: true))
    }

    func toggleShoppingItem(_ item: ShoppingItem) {
        guard let index = shoppingItems.firstIndex(where: { $0.id == item.id }) else { return }
        shoppingItems[index].isChecked.toggle()
    }

    func removeShoppingItem(_ item: ShoppingItem) {
        guard let index = shoppingItems.firstIndex(where: { $0.id == item.id }) else { return }
        // Explicit deletion removes the visible item even when it came from a planned recipe.
        // Adding that recipe to the plan again will recreate its generated ingredients.
        shoppingItems.remove(at: index)
    }

    func deleteShoppingItems(at offsets: IndexSet) { shoppingItems.remove(atOffsets: offsets) }
    func removeCheckedShoppingItems() { shoppingItems.removeAll(where: \.isChecked) }

    private func savePlan() {
        let ids = plannedMeals.mapValues { $0.map(\.id) }
        guard let data = try? JSONEncoder().encode(ids) else { return }
        defaults.set(data, forKey: planKey)
    }

    private func saveShoppingItems() {
        guard let data = try? JSONEncoder().encode(shoppingItems) else { return }
        defaults.set(data, forKey: shoppingKey)
    }
}
