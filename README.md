# Expense Tracker App

A modern, animated Flutter app for tracking your expenses and income, with multi-currency support and a beautiful, interactive UI.

## Features

- **Track Expenses & Income:** Add, edit, and delete transactions with categories and descriptions.
- **Dashboard Overview:** See your income, expenses, and balance at a glance with animated summary cards.
- **Currency Conversion:** Instantly switch between USD and VND. All amounts are converted for display using a fixed rate (1 USD = 26,000 VND).
- **Animated UI:**
  - Animated transaction list (fade + slide in)
  - Animated dashboard cards (scale/bounce in)
  - Animated button presses (scale effect)
  - Animated currency icon when switching currency
  - Smooth slide transitions between screens
- **Swipe Actions:** Swipe right to delete (with confirmation), swipe left to edit any transaction.
- **Settings:**
  - Change currency
  - Toggle dark mode
  - View and edit profile
  - Access Privacy Policy and Terms of Service (with realistic dialogs)
- **Data Security:** All data is stored securely using Firebase.

## Screenshots

> _Add screenshots or GIFs of your app here_

## Getting Started

1. **Clone the repository:**
   ```bash
   git clone https://github.com/yourusername/expense_tracker_aapp.git
   cd expense_tracker_aapp
   ```
2. **Install dependencies:**
   ```bash
   flutter pub get
   ```
3. **Run the app:**
   ```bash
   flutter run
   ```

## Main Dependencies
- [Flutter](https://flutter.dev/)
- [Provider](https://pub.dev/packages/provider)
- [Firebase Core, Auth, Firestore](https://firebase.flutter.dev/)
- [Google Fonts](https://pub.dev/packages/google_fonts)
- [intl](https://pub.dev/packages/intl)

## Project Structure
- `lib/screens/` — All main screens (dashboard, transactions, settings, etc.)
- `lib/models/` — Data models (transaction, category, user)
- `lib/utils/` — Providers, helpers, and animation widgets
- `lib/widgets/` — Custom reusable widgets

## Contributing
Pull requests are welcome! For major changes, please open an issue first to discuss what you would like to change.

## License
[MIT](LICENSE)
