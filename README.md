# MealMate

MealMate is a SwiftUI meal-planning app concept. It helps people discover simple recipes, organize meals for the week, and keep a shopping list.

## Current features

- Recipe catalogue with search
- Recipe details, ingredients, and preparation steps
- Weekly meal plan (initial version adds selected recipes to Monday)
- Editable shopping list with check-off and delete actions
- Russian-language interface

## Requirements

- macOS with Xcode 15 or later
- iOS 17.0 or later

> This repository contains the first source-code milestone. The app has not yet been built or run in Xcode, so a native iOS build verification is still required.

## Open the project

1. Open `MealMate.xcodeproj` in Xcode.
2. Select an iPhone simulator.
3. Press Run.

## Project structure

```
MealMate/
  MealMateApp.swift
  ContentView.swift
  MealMateStore.swift
MealMate.xcodeproj/
README.md
```

## Roadmap

- Persist the weekly plan and shopping list between launches
- Let users choose the day when adding a recipe
- Add recipe filters and categories
- Improve accessibility and empty states
- Add app icon and visual assets
- Build and test on an iOS simulator
