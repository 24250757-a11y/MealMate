import SwiftUI

struct ContentView: View {
    @EnvironmentObject private var store: MealMateStore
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

    private var filteredRecipes: [Recipe] {
        guard !searchText.isEmpty else { return store.recipes }
        return store.recipes.filter {
            $0.name.localizedCaseInsensitiveContains(searchText) ||
            $0.category.localizedCaseInsensitiveContains(searchText)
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

                    HStack {
                        Image(systemName: "magnifyingglass")
                            .foregroundStyle(.secondary)
                        TextField("Найти рецепт или категорию", text: $searchText)
                    }
                    .padding(14)
                    .background(Color.white)
                    .clipShape(RoundedRectangle(cornerRadius: 16))
                    .overlay(RoundedRectangle(cornerRadius: 16).stroke(Color.mealLine))

                    HStack {
                        Text("Популярные рецепты")
                            .font(.title2.bold())
                        Spacer()
                        Text("\(filteredRecipes.count) рецептов")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }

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
                    Label(recipe.difficulty, systemImage: "chart.bar")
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
                    RecipeMetric(value: recipe.difficulty, title: "сложность", icon: "chart.bar")
                    Spacer()
                    RecipeMetric(value: "\(recipe.ingredients.count)", title: "ингредиента", icon: "leaf")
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

                VStack(alignment: .leading, spacing: 10) {
                    Text("Выбери день недели").font(.headline)
                    Picker("День", selection: $selectedDay) {
                        ForEach(days, id: \\.self) { day in Text(day).tag(day) }
                    }
                    .pickerStyle(.segmented)
                    Button {
                    store.addToPlan(recipe, day: selectedDay)
                    addedToPlan = true
                } label: {
                    Label(addedToPlan ? "Добавлено в план" : "Добавить в план питания", systemImage: addedToPlan ? "checkmark.circle.fill" : "calendar.badge.plus")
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

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    Text("План питания")
                        .font(.system(size: 30, weight: .bold, design: .rounded))
                    Text("Собери меню на неделю в одном месте.")
                        .foregroundStyle(.secondary)

                    ForEach(days, id: \.self) { day in
                        VStack(alignment: .leading, spacing: 10) {
                            Text(day)
                                .font(.headline)
                                .foregroundStyle(Color.mealGreen)
                            let meals = store.plannedMeals[day] ?? []
                            if meals.isEmpty {
                                Text("Пока нет запланированных блюд")
                                    .font(.subheadline)
                                    .foregroundStyle(.secondary)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .padding(14)
                                    .background(.white)
                                    .clipShape(RoundedRectangle(cornerRadius: 14))
                            } else {
                                ForEach(meals) { recipe in
                                    HStack {
                                        Image(systemName: recipe.symbol)
                                            .foregroundStyle(recipe.tint)
                                        Text(recipe.name).font(.subheadline.weight(.medium))
                                        Spacer()
                                        Button {
                                            store.removeFromPlan(recipe, day: day)
                                        } label: {
                                            Image(systemName: "xmark.circle.fill")
                                                .foregroundStyle(.secondary)
                                        }
                                    }
                                    .padding(14)
                                    .background(.white)
                                    .clipShape(RoundedRectangle(cornerRadius: 14))
                                }
                            }
                        }
                    }

                    Text("Добавляй блюда из каталога рецептов — они появятся в плане.")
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

    var body: some View {
        NavigationStack {
            VStack(spacing: 16) {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Список покупок")
                        .font(.system(size: 30, weight: .bold, design: .rounded))
                    Text("Всё необходимое для твоих блюд.")
                        .foregroundStyle(.secondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)

                HStack {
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
                    .disabled(newItem.trimmingCharacters(in: .whitespaces).isEmpty)
                }
                .padding(10)
                .background(.white)
                .clipShape(RoundedRectangle(cornerRadius: 16))

                if store.shoppingItems.isEmpty {
                    ContentUnavailableView("Список пока пуст", systemImage: "basket", description: Text("Добавь продукты, которые нужно купить."))
                    Spacer()
                } else {
                    List {
                        ForEach(store.shoppingItems) { item in
                            Button {
                                store.toggleShoppingItem(item)
                            } label: {
                                HStack {
                                    Image(systemName: item.isChecked ? "checkmark.circle.fill" : "circle")
                                        .foregroundStyle(item.isChecked ? Color.mealGreen : .secondary)
                                    Text(item.name)
                                        .foregroundStyle(item.isChecked ? .secondary : Color.mealInk)
                                        .strikethrough(item.isChecked)
                                }
                            }
                            .listRowBackground(Color.white)
                        }
                        .onDelete(perform: store.deleteShoppingItems)
                    }
                    .listStyle(.plain)
                    .scrollContentBackground(.hidden)
                }
            }
            .padding(20)
            .background(Color.mealBackground.ignoresSafeArea())
            .toolbar(.hidden, for: .navigationBar)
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
