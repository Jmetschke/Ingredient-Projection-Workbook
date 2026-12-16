PRAGMA foreign_keys = ON;

CREATE TABLE IF NOT EXISTS weeks (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  week_start TEXT NOT NULL UNIQUE,
  label TEXT
);

CREATE TABLE IF NOT EXISTS suppliers (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  name TEXT NOT NULL UNIQUE,
  notes TEXT
);

CREATE TABLE IF NOT EXISTS products (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  name TEXT NOT NULL UNIQUE,
  sku TEXT,
  category TEXT,
  active INTEGER NOT NULL DEFAULT 1
);

CREATE TABLE IF NOT EXISTS ingredients (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  name TEXT NOT NULL UNIQUE,
  purchase_uom TEXT,
  ingredient_type TEXT NOT NULL DEFAULT 'SB/Hijnx',
  location TEXT NOT NULL DEFAULT '',
  purchase_unit_size REAL,
  cost_per_purchase_uom REAL,
  cost_per_unit REAL,
  reorder_threshold REAL,
  lead_time_days INTEGER DEFAULT 0,
  supplier_id INTEGER REFERENCES suppliers(id),
  active INTEGER NOT NULL DEFAULT 1
);

CREATE TABLE IF NOT EXISTS ingredient_costs (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  ingredient_id INTEGER NOT NULL REFERENCES ingredients(id) ON DELETE CASCADE,
  effective_week_id INTEGER REFERENCES weeks(id) ON DELETE SET NULL,
  cost_per_unit REAL NOT NULL,
  cost_per_purchase_uom REAL
);

CREATE TABLE IF NOT EXISTS product_formulas (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  product_id INTEGER NOT NULL REFERENCES products(id) ON DELETE CASCADE,
  ingredient_id INTEGER NOT NULL REFERENCES ingredients(id) ON DELETE CASCADE,
  quantity_per_unit REAL,
  quantity_uom TEXT,
  source_sheet TEXT,
  source_cell TEXT,
  source_formula TEXT,
  notes TEXT,
  UNIQUE(product_id, ingredient_id, source_sheet, source_cell)
);

CREATE TABLE IF NOT EXISTS production_batches (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  batch_type TEXT NOT NULL,
  product_id INTEGER NOT NULL REFERENCES products(id) ON DELETE CASCADE,
  week_id INTEGER NOT NULL REFERENCES weeks(id) ON DELETE CASCADE,
  quantity REAL NOT NULL DEFAULT 0,
  notes TEXT,
  created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS product_batch_sizes (
  product_id INTEGER PRIMARY KEY REFERENCES products(id) ON DELETE CASCADE,
  batch_size REAL NOT NULL,
  updated_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS latest_velocity_rows (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  uploaded_name TEXT NOT NULL,
  projected_units REAL,
  velocity_per_day REAL NOT NULL,
  product_id INTEGER REFERENCES products(id) ON DELETE SET NULL,
  product_name TEXT,
  batch_type TEXT,
  match_score REAL,
  match_method TEXT,
  uploaded_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS latest_inventory_rows (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  uploaded_name TEXT NOT NULL,
  current_qty REAL NOT NULL DEFAULT 0,
  source_qty REAL,
  ignored_for_upload INTEGER NOT NULL DEFAULT 0,
  quantity_uom TEXT,
  inventory_uom TEXT,
  grams_per_inventory_unit REAL,
  conversion_basis TEXT,
  current_qty_grams REAL,
  ingredient_id INTEGER REFERENCES ingredients(id) ON DELETE SET NULL,
  ingredient_name TEXT,
  ingredient_type TEXT,
  match_score REAL,
  match_method TEXT,
  uploaded_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS inventory_ingredient_aliases (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  alias TEXT NOT NULL,
  normalized_alias TEXT NOT NULL UNIQUE,
  ingredient_id INTEGER NOT NULL REFERENCES ingredients(id) ON DELETE CASCADE,
  created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS manual_inventory_adjustments (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  ingredient_id INTEGER REFERENCES ingredients(id) ON DELETE SET NULL,
  ingredient_name TEXT NOT NULL,
  adjustment_type TEXT NOT NULL CHECK (adjustment_type IN ('add', 'update')),
  entered_qty REAL NOT NULL,
  previous_qty REAL NOT NULL,
  resulting_qty REAL NOT NULL,
  quantity_uom TEXT NOT NULL,
  created_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE IF NOT EXISTS purchase_orders (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  ingredient_id INTEGER NOT NULL REFERENCES ingredients(id) ON DELETE CASCADE,
  supplier_id INTEGER REFERENCES suppliers(id),
  order_week_id INTEGER REFERENCES weeks(id) ON DELETE SET NULL,
  expected_week_id INTEGER REFERENCES weeks(id) ON DELETE SET NULL,
  quantity_ordered REAL NOT NULL DEFAULT 0,
  unit_cost REAL DEFAULT 0,
  status TEXT NOT NULL DEFAULT 'planned',
  notes TEXT
);

CREATE TABLE IF NOT EXISTS received_inventory (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  ingredient_id INTEGER NOT NULL REFERENCES ingredients(id) ON DELETE CASCADE,
  week_id INTEGER NOT NULL REFERENCES weeks(id) ON DELETE CASCADE,
  quantity_received REAL NOT NULL DEFAULT 0,
  notes TEXT
);

CREATE TABLE IF NOT EXISTS purchasing_recommendations (
  id INTEGER PRIMARY KEY AUTOINCREMENT,
  ingredient_id INTEGER NOT NULL REFERENCES ingredients(id) ON DELETE CASCADE,
  needed_week_id INTEGER NOT NULL REFERENCES weeks(id) ON DELETE CASCADE,
  order_week_id INTEGER NOT NULL REFERENCES weeks(id) ON DELETE CASCADE,
  recommended_qty REAL NOT NULL,
  projected_ending_qty REAL NOT NULL,
  estimated_cost REAL NOT NULL DEFAULT 0,
  reason TEXT,
  generated_at TEXT NOT NULL DEFAULT CURRENT_TIMESTAMP,
  UNIQUE(ingredient_id, needed_week_id)
);

CREATE INDEX IF NOT EXISTS idx_batches_product_week ON production_batches(product_id, week_id);
CREATE INDEX IF NOT EXISTS idx_batches_week ON production_batches(week_id);
CREATE INDEX IF NOT EXISTS idx_batch_sizes_product ON product_batch_sizes(product_id);
CREATE INDEX IF NOT EXISTS idx_latest_inventory_ingredient ON latest_inventory_rows(ingredient_id);
CREATE INDEX IF NOT EXISTS idx_inventory_alias_ingredient ON inventory_ingredient_aliases(ingredient_id);
CREATE INDEX IF NOT EXISTS idx_manual_inventory_adjustments_ingredient ON manual_inventory_adjustments(ingredient_id, created_at);
CREATE INDEX IF NOT EXISTS idx_formula_product ON product_formulas(product_id);
CREATE INDEX IF NOT EXISTS idx_formula_ingredient ON product_formulas(ingredient_id);
CREATE INDEX IF NOT EXISTS idx_receipts_week ON received_inventory(week_id);
CREATE INDEX IF NOT EXISTS idx_po_week ON purchase_orders(order_week_id);

CREATE TABLE IF NOT EXISTS inventory_unit_overrides (
  normalized_alias TEXT PRIMARY KEY,
  ingredient_id INTEGER NOT NULL REFERENCES ingredients(id) ON DELETE CASCADE,
  inventory_uom TEXT NOT NULL,
  package_weight REAL NOT NULL CHECK (package_weight > 0),
  weight_unit TEXT NOT NULL CHECK (weight_unit IN ('g', 'kg', 'lb', 'oz')),
  grams_per_inventory_unit REAL NOT NULL CHECK (grams_per_inventory_unit > 0)
);

CREATE TABLE IF NOT EXISTS ingredient_package_sizes (
  ingredient_id INTEGER PRIMARY KEY REFERENCES ingredients(id) ON DELETE CASCADE,
  inventory_uom TEXT NOT NULL,
  package_weight REAL NOT NULL CHECK (package_weight > 0),
  weight_unit TEXT NOT NULL CHECK (weight_unit IN ('g', 'kg', 'lb', 'oz')),
  grams_per_inventory_unit REAL NOT NULL CHECK (grams_per_inventory_unit > 0)
);
