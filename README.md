# Starbucks Analysis Dashboard

A data analyst project that cleans Starbucks data with Python, models it in SQL, and builds an interactive dashboard in Tableau.

Live dashboard: https://public.tableau.com/shared/M7DWBQR2M?:display_count=n&:origin=viz_share_link

## Dashboard preview

![Starbucks Analysis Dashboard](tableau/dashboard_preview.png)

## What this project does

Takes raw Starbucks data and turns it into an interactive dashboard. The questions it answers:

- Which drinks and categories have the most calories, sugar, and caffeine?
- How are Starbucks stores spread across countries, and who runs them?
- What are the highest caffeine drinks on the menu?

## Tools used

- Python (pandas) for profiling, cleaning, and validating the data
- MySQL for storing it and writing the KPI queries
- Tableau Public for the dashboard

## The data

Two datasets.

**Beverage nutrition**: 242 menu variants of 34 drinks in 9 categories. Each row is one drink in one size and milk option (for example, Caffè Latte, Tall, 2% milk), with calories, fat, sugar, caffeine, and other nutrition facts. From the Kaggle set "Nutrition facts for Starbucks Menu", via a GitHub mirror.

**Store locations**: 25,248 Starbucks stores in 73 countries, after cleaning (25,600 rows in the raw file). Each row is one store, with its country, region, city, coordinates, and ownership type. From chrismeller/StarbucksLocations on GitHub. This is a snapshot of the Starbucks store list taken in February 2017, so it shows the store network at that time, not today.

## How it works

### Step 1: Clean the data (Python + pandas)

Before changing anything, I profiled each file: its size, what one row represents, data types, missing values, value ranges, and duplicates. Every cleaning step below came from a problem found during profiling.

**Nutrition** (`notebooks/01_clean_nutrition.ipynb`)

- **Column names** had leading and trailing spaces, brackets, and `%` signs, so I converted them to snake_case (`" Total Fat (g)"` → `total_fat_g`).
- **Five column headers were misaligned in the source file.** A 100-calorie latte was listed with 85 g of carbohydrates, which is impossible (85 g × 4 kcal = 340 kcal), and sugar was higher than "total carbohydrates" in 13 rows. I tested the calorie formula (9 × fat + 4 × carbs + 4 × protein) on every row. With the original labels, calories matched in only 10 of 242 rows. After re-mapping the headers, they matched in 219 of 242 rows within 20 kcal (worst row 39 kcal off), and all four nutrition rules held on every row. The corrected mapping:

  | Label in the source file | Actual content |
  |---|---|
  | Trans Fat (g) | Saturated fat |
  | Saturated Fat (g) | Trans fat |
  | Sodium (mg) | Cholesterol |
  | Total Carbohydrates (g) | Sodium |
  | Cholesterol (mg) | Total carbohydrates |

- **One typo**: a total fat value read `"3 2"` instead of `3.2`, which made the whole column text. Fixed and converted to numbers.
- **Caffeine**: 23 values were missing: 22 said "Varies" (19 of them are tea drinks, where caffeine depends on which tea you choose) and 1 was blank. I left them as NULL, so they're excluded from averages but the drinks still count. Filling them with an average would have invented data. A check confirms that only these values were converted to NULL.
- **Vitamin and mineral columns** had `%` signs, so I stripped them and converted the columns to numbers.
- **Validation**: after the header fix, an `assert` stops the notebook if any drink's sugar exceeds its total carbohydrates (sugar is part of carbs, so it can never be higher).

**Stores** (`notebooks/02_clean_stores.ipynb`)

- **Brand filter**: the raw file also contained 348 Teavana tea shops, 2 Evolution Fresh juice bars, and 1 "Coffee House Holdings" store. These aren't Starbucks cafés, so I kept only `BrandName = "Starbucks"` (25,600 → 25,249 rows).
- **Duplicate store**: store number 19773-160973 (Yoido IFC Mall - 1F, Seoul) appeared twice under two different IDs. The copy without coordinates was the only store in the file missing them, so I treated it as the stale record and removed it (25,249 → 25,248). A check confirms that no store number repeats.
- **Columns**: kept the 8 columns the analysis needs (ID, name, ownership type, city, region, country, longitude, latitude) and dropped phone numbers, street addresses, postcodes, and timezones.
- **Ownership codes** were abbreviated, so I mapped them to labels (CO → Company Owned, LS → Licensed Store, JV → Joint Venture, FR → Franchise), with a check that no code was left unmapped.
- After cleaning, every store has coordinates and `store_id` is unique, so it can be the primary key in MySQL.

### Step 2: Model the data (MySQL)

`sql/starbucks_queries.sql` creates two tables, `nutrition` and `stores`. `notebooks/03_load_to_mysql.ipynb` loads the cleaned CSVs into them. The SQL file then runs row-count checks against the expected numbers, followed by the KPI queries:

- Number of menu variants and distinct drinks; average calories, sugar, and caffeine
- Average calories and average caffeine by category
- Top 5 highest caffeine drinks (one size and milk option per row, not totals)
- Store counts by country, region, and city

Region codes only mean something within their own country (for example, "11" is Seoul in Korea and Beijing in China, and appears in 8 countries), so the region and city queries always group by country as well.

### Step 3: Build the dashboard (Tableau)

Connected Tableau to the cleaned CSVs, built the KPI cards and charts, gave it a Starbucks-themed design, and published it to Tableau Public. I cross-checked the dashboard numbers against the SQL query results.

## What's in the dashboard

KPI cards for menu variants (242), average calories, average sugar, and average caffeine. Then:

- Average calories by category (bar chart)
- Top 5 highest caffeine drinks (bar chart, each bar is one specific size, e.g. Brewed Coffee (Venti))
- Average caffeine by category (bar chart)
- Beverage category distribution (pie chart, menu variants per category)
- Starbucks global presence (world map of stores, coloured by ownership type)
- Stores by country (bar chart, top 10)

## Key insights

**Nutrition**

- Across the menu, the average variant has about 194 calories, 33 g of sugar, and 90 mg of caffeine.
- Smoothies (282 kcal on average) and Frappuccino Blended Coffee (277 kcal) carry the most calories. Plain brewed coffee has almost none (about 4 kcal).
- Frappuccino Blended Coffee is also the sugariest category, at 57 g of sugar on average.
- Brewed coffee has the most caffeine, by far: 294 mg on average, more than double the next category (Shaken Iced Beverages, 140 mg). The single highest-caffeine option is a Venti Brewed Coffee at 410 mg. Frappuccino Blended Crème drinks contain no caffeine.

**Stores (February 2017)**

- The US has 13,311 stores, 53% of all stores worldwide. The top five countries (US, China, Canada, Japan, South Korea) account for 78%.
- 46% of stores are company owned and 37% are licensed (for example, cafés inside airports and supermarkets).
- Joint ventures are concentrated in East Asia: China, Japan, and South Korea hold 83% of all joint-venture stores, and every South Korean store is a joint venture. Starbucks uses a different expansion model in different regions.

## Known limitations

- **Missing size on some nutrition rows.** For 2%, soy milk, and whole milk rows, the size isn't written in `beverage_prep`. It's only implied by row order (each size block starts with a row like "Tall Nonfat Milk"). Averages and the charts shown aren't affected. The top 5 chart uses the maximum value per drink label (not the sum), so every bar is the real value of one menu variant, and all five top results are rows with their size written out.
- **City names are inconsistent**: different capitalisation ("Dubai" and "DUBAI") and, in China, both Chinese and English names for the same city. City-level counts are approximate, so the dashboard doesn't show a city chart.
- **The store data is from 2017.** Starbucks has opened many more stores since then.
- **No sales data.** Starbucks doesn't publish sales by drink or store, so the project sticks to nutrition and store locations.

## Folder structure

```
starbucks-analysis/
├── data/
│   ├── raw/           (original data, never edited)
│   └── cleaned/       (cleaned data, produced by the notebooks)
├── notebooks/
│   ├── 01_clean_nutrition.ipynb
│   ├── 02_clean_stores.ipynb
│   └── 03_load_to_mysql.ipynb
├── sql/
│   └── starbucks_queries.sql
├── tableau/           (Tableau dashboard file + preview image)
└── README.md
```

## How to run it

1. Clone the repo and install the Python packages:
   ```
   pip install pandas sqlalchemy mysql-connector-python python-dotenv
   ```
2. Run `01_clean_nutrition.ipynb` and `02_clean_stores.ipynb` to rebuild the cleaned CSVs from the raw data.
3. Copy `.env.example` to `.env` and add your MySQL username and password.
4. In MySQL, run **Part 1** of `sql/starbucks_queries.sql` to create the database and tables. (Part 1 drops and recreates the tables, so it deletes any data already loaded.)
5. Run `03_load_to_mysql.ipynb` once to load the data.
6. Run **Parts 2 and 3** of the SQL file: the checks should return 242 nutrition rows, 23 NULL caffeine values, 25,248 stores, and 0 stores without coordinates.
7. Open `tableau/Starbucks Analysis Dashboard.twbx` in Tableau Public to explore the dashboard.
