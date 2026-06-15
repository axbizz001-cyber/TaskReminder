# TaskR — Task Reminder App

A production-oriented Flutter task reminder application designed using Clean Architecture, Riverpod, Material 3, local preferences, local notifications for deadlines, input validation, sanitization, and a Supabase PostgreSQL backend.

The app uses a single, premium **Light Mode** design featuring clean canvas styling, sleek shadow elevations, and high-contrast Indigo and Teal accents.

---

## Supabase Database Setup

TaskR integrates directly with Supabase. The database setup includes tables for user `profiles` and `tasks` with strict Row-Level Security (RLS) policies.

### Project Details:
- **Project URL**: `https://sizpcujxbymciigvjohl.supabase.co`
- **Publishable Key**: `sb_publishable_KXEbP3j88H1MDuRDT9dkFg_Wa72fK6b`

### Applying Migrations:
Apply the database migrations in `supabase/migrations/` to prepare the database schema.

With the Supabase CLI, run:
```bash
supabase login
supabase init
supabase link --project-ref sizpcujxbymciigvjohl
supabase db push
```

*Note: Migrations will drop the old `journal_entries` table, create the new `tasks` table with appropriate due date indices, and set up user profiles.*

---

## Getting Started

### Install Dependencies:
```bash
flutter pub get
```

### Run the Application:
To run on Microsoft Edge:
```bash
flutter run -d edge
```

To run on Windows desktop:
```bash
flutter run -d windows
```

To run on your default connected device:
```bash
flutter run
```

### Troubleshooting:
If you experience caching issues or errors from previous builds, clean the cache and fetch dependencies fresh:
```bash
flutter clean
flutter pub get
flutter run -d edge
```

---

## Testing & Quality

To run the unit tests:
```bash
flutter test
```

To run the static analysis:
```bash
flutter analyze
```
