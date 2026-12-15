import SwiftUI

struct ContentView: View {
    @State private var selectedTab = 0

    var body: some View {
        TabView(selection: $selectedTab) {
            RecipeListView()
                .tabItem { Label("Рецепты", systemImage: "fork.knife") }
                .tag(0)

            MealPlanView()
                .tabItem { Label("План", systemImage: "calendar") }
                .tag(1)

            ShoppingListView()
                .tabItem { Label("Покупки", systemImage: "basket") }
                .tag(2)
        }
        .tint(Color.mealGreen)
    }
}

struct RecipeListView: View {
    @EnvironmentObject private var store: MealMateStore
    @State private var searchText = ""
    @State private var selectedCategory = "Все"

    private var categories: [String] {
        let preferredOrder = ["Завтрак", "Обед", "Ужин", "Перекус"]
        let available = Set(store.recipes.map(\.category))
        return ["Все"] + preferredOrder.filter { available.contains($0) }
    }

    private var filteredRecipes: [Recipe] {
        let query = searchText.trimmingCharacters(in: .whitespacesAndNewlines)
        return store.recipes.filter { recipe in
            let matchesCategory = selectedCategory == "Все" || recipe.category == selectedCategory
            let matchesSearch = query.isEmpty ||
                recipe.name.localizedCaseInsensitiveContains(query) ||
                recipe.category.localizedCaseInsensitiveContains(query) ||
                recipe.description.localizedCaseInsensitiveContains(query) ||
                recipe.ingredients.contains { $0.localizedCaseInsensitiveContains(query) }
            return matchesCategory && matchesSearch
        }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("MEALMATE")
                            .font(.caption.weight(.bold))
                            .tracking(2)
                            .foregroundStyle(Color.mealGreen)
                        Text("Что будем\nготовить сегодня?")
                            .font(.system(size: 32, weight: .bold, design: .rounded))
                            .foregroundStyle(Color.mealInk)
                        Text("Вкусные идеи для каждого дня.")
                            .foregroundStyle(.secondary)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.top, 12)

                    HStack(spacing: 10) {
                        Image(systemName: "magnifyingglass")
                            .foregroundStyle(.secondary)
                        TextField("Найти рецепт или ингредиент", text: $searchText)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                        if !searchText.isEmpty {
                            Button {
                                searchText = ""
                            } label: {
                                Image(systemName: "xmark.circle.fill")
                                    .foregroundStyle(.tertiary)
                            }
                        }
                    }
                    .padding(14)
                    .background(.white)
                    .clipShape(RoundedRectangle(cornerRadius: 16))
                    .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color.mealLine))

                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 8) {
                            ForEach(categories, id: \.self) { category in
                                Button {
                                    selectedCategory = category
                                } label: {
                                    Text(category)
                                        .font(.subheadline.weight(.semibold))
                                        .padding(.horizontal, 16)
                                        .padding(.vertical, 10)
                                        .foregroundStyle(selectedCategory == category ? .white : Color.mealInk)
                                        .background(
                                            selectedCategory == category ? Color.mealGreen : .white,
                                            in: Capsule()
                                        )
                                        .overlay(Capsule().stroke(selectedCategory == category ? Color.mealGreen : Color.mealLine))
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }

                    HStack {
                        Text(selectedCategory == "Все" ? "Все рецепты" : selectedCategory)
                            .font(.title2.bold())
                        Spacer()
                        Text("\(filteredRecipes.count) рецептов")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }

                    if filteredRecipes.isEmpty {
                        ContentUnavailableView.search(text: searchText)
                            .frame(maxWidth: .infinity)
                            .padding(.top, 24)
                    } else {
                        LazyVStack(spacing: 12) {
                            ForEach(filteredRecipes) { recipe in
                                NavigationLink {
                                    RecipeDetailView(recipe: recipe)
                                } label: {
                                    RecipeCard(recipe: recipe)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }
                .padding(20)
            }
            .background(Color.mealBackground.ignoresSafeArea())
            .toolbar(.hidden, for: .navigationBar)
        }
    }
}

struct RecipeCard: View {
    let recipe: Recipe

    var body: some View {
        HStack(spacing: 14) {
            ZStack {
                RoundedRectangle(cornerRadius: 16)
                    .fill(recipe.tint.opacity(0.16))
                Image(systemName: recipe.symbol)
                    .font(.system(size: 34))
                    .foregroundStyle(recipe.tint)
            }
            .frame(width: 82, height: 82)

            VStack(alignment: .leading, spacing: 6) {
                Text(recipe.category.uppercased())
                    .font(.caption2.weight(.bold))
                    .tracking(1)
                    .foregroundStyle(Color.mealGreen)
                Text(recipe.name)
                    .font(.headline)
                    .foregroundStyle(Color.mealInk)
                HStack(spacing: 12) {
                    Label("\(recipe.minutes) мин", systemImage: "clock")
                    Label("\(recipe.servings) порц.", systemImage: "person.2")
                }
                .font(.caption)
                .foregroundStyle(.secondary)
            }
            Spacer(minLength: 0)
            Image(systemName: "chevron.right")
                .font(.caption.weight(.bold))
                .foregroundStyle(.tertiary)
        }
        .padding(12)
        .background(.white)
        .clipShape(RoundedRectangle(cornerRadius: 20))
        .overlay(RoundedRectangle(cornerRadius: 20).stroke(Color.mealLine))
    }
}

struct RecipeDetailView: View {
    @EnvironmentObject private var store: MealMateStore
    let recipe: Recipe
    @State private var selectedDay = "Пн"
    @State private var addedToPlan = false
    private let days = ["Пн", "Вт", "Ср", "Чт", "Пт", "Сб", "Вс"]

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                ZStack {
                    RoundedRectangle(cornerRadius: 28)
                        .fill(recipe.tint.opacity(0.16))
                    Image(systemName: recipe.symbol)
                        .font(.system(size: 88))
                        .foregroundStyle(recipe.tint)
                }
                .frame(height: 220)

                VStack(alignment: .leading, spacing: 8) {
                    Text(recipe.category.uppercased())
                        .font(.caption.weight(.bold))
                        .tracking(1.2)
                        .foregroundStyle(Color.mealGreen)
                    Text(recipe.name)
                        .font(.system(size: 30, weight: .bold, design: .rounded))
                        .foregroundStyle(Color.mealInk)
                    Text(recipe.description)
                        .foregroundStyle(.secondary)
                }

                HStack(spacing: 0) {
                    RecipeMetric(value: "\(recipe.minutes)", title: "минут", icon: "clock")
                    Spacer()
                    RecipeMetric(value: "\(recipe.servings)", title: "порции", icon: "person.2")
                    Spacer()
                    RecipeMetric(value: "\(recipe.ingredients.count)", title: "ингредиентов", icon: "leaf")
                }
                .padding(16)
                .background(.white)
                .clipShape(RoundedRectangle(cornerRadius: 18))

                VStack(alignment: .leading, spacing: 12) {
                    Text("Ингредиенты").font(.title2.bold())
                    ForEach(recipe.ingredients, id: \.self) { item in
                        Label(item, systemImage: "checkmark.circle")
                            .foregroundStyle(Color.mealInk)
                    }
                }

                VStack(alignment: .leading, spacing: 12) {
                    Text("Приготовление").font(.title2.bold())
                    ForEach(Array(recipe.steps.enumerated()), id: \.offset) { index, step in
                        HStack(alignment: .top, spacing: 12) {
                            Text("\(index + 1)")
                                .font(.headline)
                                .foregroundStyle(.white)
                                .frame(width: 30, height: 30)
                                .background(Color.mealGreen, in: Circle())
                            Text(step).foregroundStyle(Color.mealInk)
                        }
                    }
                }

                VStack(alignment: .leading, spacing: 12) {
                    Text("Добавить в план").font(.title2.bold())
                    HStack {
                        Label("День недели", systemImage: "calendar")
                            .foregroundStyle(.secondary)
                        Spacer()
                        Picker("День", selection: $selectedDay) {
                            ForEach(days, id: \.self) { day in
                                Text(day).tag(day)
                            }
                        }
                        .pickerStyle(.menu)
                        .tint(Color.mealGreen)
                    }
                    .padding(14)
                    .background(.white)
                    .clipShape(RoundedRectangle(cornerRadius: 14))

                    Button {
                        store.addToPlan(recipe, day: selectedDay)
                        addedToPlan = true
                    } label: {
                        Label(
                            addedToPlan ? "Добавлено на \(selectedDay)" : "Добавить в план питания",
                            systemImage: addedToPlan ? "checkmark.circle.fill" : "calendar.badge.plus"
                        )
                        .font(.headline)
                        .frame(maxWidth: .infinity)
                        .padding()
                        .foregroundStyle(.white)
                        .background(Color.mealGreen, in: RoundedRectangle(cornerRadius: 16))
                    }
                }
            }
            .padding(20)
        }
        .background(Color.mealBackground.ignoresSafeArea())
        .onChange(of: selectedDay) { _, _ in
            addedToPlan = false
        }
        .navigationTitle("Рецепт")
        .navigationBarTitleDisplayMode(.inline)
    }
}

struct RecipeMetric: View {
    let value: String
    let title: String
    let icon: String

    var body: some View {
        VStack(spacing: 5) {
            Image(systemName: icon).foregroundStyle(Color.mealGreen)
            Text(value).font(.headline)
            Text(title).font(.caption2).foregroundStyle(.secondary)
        }
    }
}

struct MealPlanView: View {
    @EnvironmentObject private var store: MealMateStore
    private let days = ["Пн", "Вт", "Ср", "Чт", "Пт", "Сб", "Вс"]

    private var plannedCount: Int {
        store.plannedMeals.values.reduce(0) { $0 + $1.count }
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text("План питания")
                            .font(.system(size: 30, weight: .bold, design: .rounded))
                        Text("Собери меню на неделю в одном месте.")
                            .foregroundStyle(.secondary)
                        Text("\(plannedCount) блюд запланировано")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(Color.mealGreen)
                            .padding(.top, 4)
                    }

                    ForEach(days, id: \.self) { day in
                        VStack(alignment: .leading, spacing: 10) {
                            HStack {
                                Text(day)
                                    .font(.headline)
                                    .foregroundStyle(Color.mealGreen)
                                Spacer()
                                Text("\((store.plannedMeals[day] ?? []).count) блюд")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }

                            let meals = store.plannedMeals[day] ?? []
                            if meals.isEmpty {
                                HStack(spacing: 10) {
                                    Image(systemName: "plus.circle")
                                        .foregroundStyle(Color.mealGreen)
                                    Text("Добавь блюдо из каталога рецептов")
                                        .font(.subheadline)
                                        .foregroundStyle(.secondary)
                                }
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .padding(14)
                                .background(.white)
                                .clipShape(RoundedRectangle(cornerRadius: 14))
                            } else {
                                ForEach(meals) { recipe in
                                    HStack(spacing: 12) {
                                        Image(systemName: recipe.symbol)
                                            .font(.title3)
                                            .foregroundStyle(recipe.tint)
                                            .frame(width: 38, height: 38)
                                            .background(recipe.tint.opacity(0.12), in: RoundedRectangle(cornerRadius: 10))
                                        VStack(alignment: .leading, spacing: 3) {
                                            Text(recipe.name)
                                                .font(.subheadline.weight(.semibold))
                                                .foregroundStyle(Color.mealInk)
                                            Text("\(recipe.category) · \(recipe.minutes) мин")
                                                .font(.caption)
                                                .foregroundStyle(.secondary)
                                        }
                                        Spacer()
                                        Button {
                                            store.removeFromPlan(recipe, day: day)
                                        } label: {
                                            Image(systemName: "trash")
                                                .foregroundStyle(.secondary)
                                                .padding(8)
                                        }
                                        .accessibilityLabel("Удалить \(recipe.name) из плана")
                                    }
                                    .padding(10)
                                    .background(.white)
                                    .clipShape(RoundedRectangle(cornerRadius: 14))
                                }
                            }
                        }
                    }

                    Text("Ингредиенты запланированных блюд автоматически попадают в список покупок.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .padding(.top, 4)
                }
                .padding(20)
            }
            .background(Color.mealBackground.ignoresSafeArea())
            .toolbar(.hidden, for: .navigationBar)
        }
    }
}

struct ShoppingListView: View {
    @EnvironmentObject private var store: MealMateStore
    @State private var newItem = ""

    private var pendingItems: [ShoppingItem] {
        store.shoppingItems.filter { !$0.isChecked }
    }

    private var checkedItems: [ShoppingItem] {
        store.shoppingItems.filter(\.isChecked)
    }

    var body: some View {
        NavigationStack {
            VStack(spacing: 16) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Список покупок")
                        .font(.system(size: 30, weight: .bold, design: .rounded))
                    Text("Всё необходимое для твоих блюд.")
                        .foregroundStyle(.secondary)
                    if !store.shoppingItems.isEmpty {
                        Text("Куплено: \(checkedItems.count) из \(store.shoppingItems.count)")
                            .font(.caption.weight(.semibold))
                            .foregroundStyle(Color.mealGreen)
                            .padding(.top, 4)
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                HStack(spacing: 10) {
                    TextField("Добавить продукт", text: $newItem)
                        .textFieldStyle(.plain)
                        .onSubmit(addItem)
                    Button(action: addItem) {
                        Image(systemName: "plus")
                            .font(.headline)
                            .foregroundStyle(.white)
                            .frame(width: 42, height: 42)
                            .background(Color.mealGreen, in: RoundedRectangle(cornerRadius: 12))
                    }
                    .disabled(newItem.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                }
                .padding(10)
                .background(.white)
                .clipShape(RoundedRectangle(cornerRadius: 16))

                if store.shoppingItems.isEmpty {
                    ContentUnavailableView(
                        "Список пока пуст",
                        systemImage: "basket",
                        description: Text("Добавь продукты вручную или выбери рецепт.")
                    )
                    Spacer()
                } else {
                    if !checkedItems.isEmpty {
                        HStack {
                            Spacer()
                            Button("Убрать купленные (\(checkedItems.count))") {
                                store.removeCheckedShoppingItems()
                            }
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(Color.mealGreen)
                        }
                    }

                    List {
                        if !pendingItems.isEmpty {
                            Section("Нужно купить") {
                                ForEach(pendingItems) { item in
                                    shoppingRow(item)
                                }
                            }
                        }
                        if !checkedItems.isEmpty {
                            Section("Уже куплено") {
                                ForEach(checkedItems) { item in
                                    shoppingRow(item)
                                }
                            }
                        }
                    }
                    .listStyle(.insetGrouped)
                    .scrollContentBackground(.hidden)
                }
            }
            .padding(20)
            .background(Color.mealBackground.ignoresSafeArea())
            .toolbar(.hidden, for: .navigationBar)
        }
    }

    private func shoppingRow(_ item: ShoppingItem) -> some View {
        Button {
            store.toggleShoppingItem(item)
        } label: {
            HStack(spacing: 12) {
                Image(systemName: item.isChecked ? "checkmark.circle.fill" : "circle")
                    .foregroundStyle(item.isChecked ? Color.mealGreen : .secondary)
                VStack(alignment: .leading, spacing: 3) {
                    Text(item.name)
                        .foregroundStyle(item.isChecked ? .secondary : Color.mealInk)
                        .strikethrough(item.isChecked)
                    if !item.quantitySummary.isEmpty {
                        Text(item.quantitySummary)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                Spacer()
            }
            .contentShape(Rectangle())
        }
        .listRowBackground(Color.white)
        .swipeActions(edge: .trailing, allowsFullSwipe: true) {
            if item.isManual && item.sourceQuantities.isEmpty {
                Button(role: .destructive) {
                    store.removeShoppingItem(item)
                } label: {
                    Label("Удалить", systemImage: "trash")
                }
            }
        }
    }

    private func addItem() {
        store.addShoppingItem(newItem)
        newItem = ""
    }
}

extension Color {
    static let mealGreen = Color(red: 0.16, green: 0.43, blue: 0.32)
    static let mealInk = Color(red: 0.12, green: 0.17, blue: 0.14)
    static let mealBackground = Color(red: 0.96, green: 0.97, blue: 0.94)
    static let mealLine = Color(red: 0.89, green: 0.92, blue: 0.88)
}
