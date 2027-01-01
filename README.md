# RecipeBook

A recipe app built with Flutter as a study project. It runs on Android and in the browser, and keeps all data on the device in SQLite. The interface is in Russian.

<p>
  <img src="docs/home.png" width="240" alt="Home screen with search and popular recipes">
  <img src="docs/recipe.png" width="240" alt="Recipe screen with cooking time and ingredients">
  <img src="docs/categories.png" width="240" alt="Recipe categories">
</p>

## Features

- Search by dish or ingredient, with category, difficulty and time filters
- Add your own recipes with photos
- Favourites
- Shopping list filled from a recipe's ingredients
- Dark theme

## Run

```powershell
flutter pub get
flutter run -d edge
flutter test
flutter build apk --release
```

## Structure

Code is grouped by feature in `lib/features`; state is managed with `provider`. Unit and widget tests are in `test`. The database schema is in [database/schema.sql](database/schema.sql).
