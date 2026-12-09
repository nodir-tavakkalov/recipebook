-- RecipeBook SQLite schema from database/recipebook.db

CREATE TABLE recipes (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  title TEXT NOT NULL CHECK (length(trim(title)) > 0),
  description TEXT NOT NULL,
  category TEXT NOT NULL CHECK (length(trim(category)) > 0),
  cooking_time INTEGER NOT NULL CHECK (cooking_time > 0),
  difficulty TEXT NOT NULL CHECK (length(trim(difficulty)) > 0),
  servings INTEGER NOT NULL CHECK (servings > 0),
  image_path TEXT NOT NULL DEFAULT '',
  is_favorite INTEGER NOT NULL DEFAULT 0 CHECK (is_favorite IN (0, 1)),
  is_custom INTEGER NOT NULL DEFAULT 0 CHECK (is_custom IN (0, 1))
);

CREATE TABLE ingredients (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  recipe_id INTEGER NOT NULL REFERENCES recipes(id) ON DELETE CASCADE,
  name TEXT NOT NULL CHECK (length(trim(name)) > 0),
  quantity REAL NOT NULL CHECK (quantity >= 0),
  unit TEXT NOT NULL
);

CREATE TABLE cooking_steps (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  recipe_id INTEGER NOT NULL REFERENCES recipes(id) ON DELETE CASCADE,
  step_number INTEGER NOT NULL CHECK (step_number > 0),
  description TEXT NOT NULL CHECK (length(trim(description)) > 0),
  UNIQUE (recipe_id, step_number)
);

CREATE TABLE shopping_items (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  name TEXT NOT NULL CHECK (length(trim(name)) > 0),
  quantity REAL NOT NULL CHECK (quantity >= 0),
  unit TEXT NOT NULL,
  is_purchased INTEGER NOT NULL DEFAULT 0 CHECK (is_purchased IN (0, 1))
);

CREATE INDEX ingredients_by_recipe ON ingredients(recipe_id);

CREATE TABLE app_settings (
  key TEXT PRIMARY KEY,
  value TEXT NOT NULL
);
