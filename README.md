# Spendly

Personal expense and budget tracker built with Flutter, Provider and a local `sqflite` database.

## Features
- Add, edit and delete income and expense transactions
- Search and filter transactions by type and category
- Monthly budget plus per-category budget limits with progress bars
- Weekly / monthly / yearly reports (pie chart and income vs expenses bars)
- Custom categories (name, icon, colour)
- Currency choice, dark mode
- JSON backup (share) and restore

## Architecture
```
lib/
  core/            theme, formatting, category icons/colours
  data/
    database/      LocalStore interface, SqliteStore (sqflite), MemoryStore (web preview only)
    models/        Category, MoneyTransaction (toMap / fromMap)
    repositories/  FinanceRepository (validation + persistence + backup)
    services/      BackupService (share / file picker)
  domain/          Analytics (totals, budgets, reports) and Validators
  presentation/
    state/         FinanceController (ChangeNotifier)
    screens/       UI screens
    widgets/       reusable widgets
```

## Run
```
flutter pub get
flutter analyze
flutter test
flutter run            # on a connected Android phone
flutter build apk --release
```
On Chrome (`flutter run -d chrome`) sqflite is not available, so the app uses an in-memory
store with sample data for layout inspection only. On Android everything is stored in sqflite.
