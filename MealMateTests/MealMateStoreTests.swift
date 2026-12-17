import XCTest
@testable import MealMate

final class MealMateStoreTests: XCTestCase {
    private var defaults: UserDefaults!
    private var suiteName: String!

    override func setUp() {
        super.setUp()
        suiteName = "MealMateTests-\(UUID().uuidString)"
        defaults = UserDefaults(suiteName: suiteName)
    }

    override func tearDown() {
        defaults.removePersistentDomain(forName: suiteName)
        defaults = nil
        suiteName = nil
        super.tearDown()
    }

    @MainActor
    func testCatalogueMatchesPrototypeRecipeCount() {
        let store = MealMateStore(defaults: defaults)
        XCTAssertEqual(store.recipes.count, 8)
    }

    @MainActor
    func testAddingRecipeAddsItToSelectedDayAndAddsIngredients() {
        let store = MealMateStore(defaults: defaults)
        let recipe = store.recipes[0]

        store.addToPlan(recipe, day: "Ср")

        XCTAssertEqual(store.plannedMeals["Ср"]?.map(\.id), [recipe.id])
        XCTAssertEqual(store.shoppingItems.map(\.name), recipe.ingredients.map { $0.components(separatedBy: " — ").first ?? $0 })
    }

    @MainActor
    func testAddingSameRecipeTwiceDoesNotDuplicateMealOrIngredients() {
        let store = MealMateStore(defaults: defaults)
        let recipe = store.recipes[0]

        store.addToPlan(recipe, day: "Пн")
        store.addToPlan(recipe, day: "Пн")

        XCTAssertEqual(store.plannedMeals["Пн"]?.count, 1)
        XCTAssertEqual(store.shoppingItems.count, recipe.ingredients.count)
    }

    @MainActor
    func testManualShoppingItemsAreTrimmedAndDeduplicatedIgnoringCase() {
        let store = MealMateStore(defaults: defaults)

        store.addShoppingItem("  Молоко  ")
        store.addShoppingItem("молоко")

        XCTAssertEqual(store.shoppingItems.map(\.name), ["Молоко"])
    }

    @MainActor
    func testShoppingItemCanBeCheckedAndRemoved() {
        let store = MealMateStore(defaults: defaults)
        store.addShoppingItem("Хлеб")
        let item = try! XCTUnwrap(store.shoppingItems.first)

        store.toggleShoppingItem(item)
        XCTAssertTrue(store.shoppingItems.first?.isChecked == true)

        store.removeShoppingItem(item)
        XCTAssertTrue(store.shoppingItems.isEmpty)
    }

    @MainActor
    func testPlanAndShoppingListPersistBetweenStoreInstances() {
        let firstStore = MealMateStore(defaults: defaults)
        let recipe = firstStore.recipes[1]
        firstStore.addToPlan(recipe, day: "Пт")
        firstStore.addShoppingItem("Кофе")

        let reopenedStore = MealMateStore(defaults: defaults)

        XCTAssertEqual(reopenedStore.plannedMeals["Пт"]?.map(\.id), [recipe.id])
        XCTAssertTrue(reopenedStore.shoppingItems.contains { $0.name == "Кофе" })
        XCTAssertTrue(reopenedStore.shoppingItems.contains { $0.name == (recipe.ingredients[0].components(separatedBy: " — ").first ?? recipe.ingredients[0]) })
    }

    @MainActor
    func testRemovingLastPlannedOccurrenceRemovesGeneratedItemsButKeepsManualOnes() {
        let store = MealMateStore(defaults: defaults)
        let recipe = store.recipes[0]
        store.addToPlan(recipe, day: "Пн")
        store.addShoppingItem("Молоко")

        store.removeFromPlan(recipe, day: "Пн")

        XCTAssertEqual(store.shoppingItems.map(\.name), ["Молоко"])
        XCTAssertTrue(store.shoppingItems.first?.isManual == true)
    }

    @MainActor
    func testRemovingOneDayKeepsIngredientsWhenRecipeIsPlannedOnAnotherDay() {
        let store = MealMateStore(defaults: defaults)
        let recipe = store.recipes[0]
        store.addToPlan(recipe, day: "Пн")
        store.addToPlan(recipe, day: "Вт")

        store.removeFromPlan(recipe, day: "Пн")

        XCTAssertEqual(store.plannedMeals["Вт"]?.map(\.id), [recipe.id])
        XCTAssertEqual(store.shoppingItems.count, recipe.ingredients.count)
    }

    @MainActor
    func testGeneratedShoppingItemCanBeDeletedDirectly() {
        let store = MealMateStore(defaults: defaults)
        let recipe = store.recipes[0]
        store.addToPlan(recipe, day: "Пн")
        let ingredient = try! XCTUnwrap(store.shoppingItems.first)

        store.removeShoppingItem(ingredient)

        XCTAssertFalse(store.shoppingItems.contains { $0.id == ingredient.id })
        XCTAssertEqual(store.plannedMeals["Пн"]?.map(\\.id), [recipe.id])
    }

    @MainActor
    func testDeletedGeneratedItemIsRecreatedWhenRecipeIsAddedAgain() {
        let store = MealMateStore(defaults: defaults)
        let recipe = store.recipes[0]
        store.addToPlan(recipe, day: "Пн")
        let ingredient = try! XCTUnwrap(store.shoppingItems.first)
        store.removeShoppingItem(ingredient)

        store.removeFromPlan(recipe, day: "Пн")
        store.addToPlan(recipe, day: "Вт")

        XCTAssertTrue(store.shoppingItems.contains { $0.name == ingredient.name })
    }

    @MainActor
    func testSharedIngredientRemainsUntilAllSourceRecipesAreRemoved() {
        let store = MealMateStore(defaults: defaults)
        let pasta = store.recipes.first { $0.id == "pasta" }!
        let salmon = store.recipes.first { $0.id == "salmon-vegetables" }!
        store.addToPlan(pasta, day: "Пн")
        store.addToPlan(salmon, day: "Вт")

        store.removeFromPlan(pasta, day: "Пн")

        let oil = store.shoppingItems.first { $0.name == "Оливковое масло" }
        XCTAssertTrue(oil?.quantitySummary.contains("1 ст. л.") == true)
        XCTAssertNotNil(oil)
    }

    @MainActor
    func testManualIngredientSurvivesAfterItsRecipeIsRemovedFromPlan() {
        let store = MealMateStore(defaults: defaults)
        let recipe = store.recipes[0]
        store.addToPlan(recipe, day: "Пн")
        store.addShoppingItem("Авокадо")

        store.removeFromPlan(recipe, day: "Пн")

        XCTAssertEqual(store.shoppingItems.map(\.name), ["Авокадо"])
        XCTAssertTrue(store.shoppingItems.first?.isManual == true)
    }

    @MainActor
    func testLegacyShoppingItemDataDecodesWithoutSourceMetadata() throws {
        let legacyJSON = """
        {"id":"00000000-0000-0000-0000-000000000001","name":"Соль","isChecked":false}
        """
        let item = try JSONDecoder().decode(ShoppingItem.self, from: Data(legacyJSON.utf8))

        XCTAssertEqual(item.name, "Соль")
        XCTAssertTrue(item.isManual)
        XCTAssertTrue(item.sourceQuantities.isEmpty)
    }

    @MainActor
    func testInvalidDayIsIgnored() {
        let store = MealMateStore(defaults: defaults)

        store.addToPlan(store.recipes[0], day: "Неизвестный день")

        XCTAssertTrue(store.plannedMeals.isEmpty)
        XCTAssertTrue(store.shoppingItems.isEmpty)
    }
}
