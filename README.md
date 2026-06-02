# Expense Tracker App

A modern, animated Flutter app for tracking your expenses and income, with multi-currency support and a beautiful, interactive UI.

---

## Features

- **Track Expenses & Income:** Add, edit, and delete transactions with categories and descriptions.
- **Dashboard Overview:** See your income, expenses, and balance at a glance with animated summary cards.
- **Budgets:** Set monthly limits for categories and track your spending progress.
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

---

## 📸 App Showcase & Screenshots

Explore the premium, modern visual aesthetics and fluid gesture animations of **Expense Tracker**:

<table align="center">
  <tr>
    <td align="center" valign="top" width="50%">
      <b>📊 Dynamic Dashboard</b><br/>
      <sub>Track income, expenses & wallets with vibrant quick access cards</sub><br/><br/>
      <img src="assets/screenshots/dashboard.png" width="280" alt="Dashboard Screen" style="border-radius: 12px; box-shadow: 0 4px 10px rgba(0,0,0,0.15);"/>
    </td>
    <td align="center" valign="top" width="50%">
      <b>💼 Transactions Management</b><br/>
      <sub>Track all transactions with categories, wallet and descriptions</sub><br/><br/>
      <img src="assets/screenshots/transactions.png" width="280" alt="Transactions Screen" style="border-radius: 12px; box-shadow: 0 4px 10px rgba(0,0,0,0.15);"/>
    </td>
  </tr>
  <tr>
    <td align="center" valign="top" width="50%">
      <b>💸 Smart Budgets & Hạn Mức</b><br/>
      <sub>Set limits per category with smooth anti-overlapping keyboard forms</sub><br/><br/>
      <img src="assets/screenshots/budgets.png" width="280" alt="Budgets Screen" style="border-radius: 12px; box-shadow: 0 4px 10px rgba(0,0,0,0.15);"/>
    </td>
    <td align="center" valign="top" width="50%">
      <b>⚙️ Swipable Currency Toggle</b><br/>
      <sub>Gesture-based swipe toggle for USD/VND conversion and fluid dark mode</sub><br/><br/>
      <img src="assets/screenshots/settings.png" width="280" alt="Settings & Toggle Screen" style="border-radius: 12px; box-shadow: 0 4px 10px rgba(0,0,0,0.15);"/>
    </td>
  </tr>
</table>

---

## App Navigation

- The app uses a **bottom navigation bar** for main sections: Home, Transactions, Budgets, and Settings.
- **Each main screen is a tab**—there is only one version of each (e.g., Budgets always shows with both the app bar and bottom navigation).
- **Quick Access** and other shortcuts always switch tabs, never push duplicate screens.

---

## How Navigation Works

- **To navigate to Budgets or Transactions:**  
  The app switches the selected tab in the bottom navigation bar.  
  _No duplicate screens, always a single source of truth for each main section._
- **Other screens (e.g., Add Transaction, Edit Profile):**  
  Are pushed on top of the current tab as needed.

---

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
3. **Firebase Setup:**
   - Add your `google-services.json` (Android) and `GoogleService-Info.plist` (iOS) to the respective platform folders.
   - Update `lib/firebase_options.dart` if needed.
4. **Run the app:**
   ```bash
   flutter run
   ```

---

## Main Dependencies

- [Flutter](https://flutter.dev/)
- [Provider](https://pub.dev/packages/provider)
- [Firebase Core, Auth, Firestore](https://firebase.flutter.dev/)
- [Google Fonts](https://pub.dev/packages/google_fonts)
- [intl](https://pub.dev/packages/intl)

---

## Project Structure

- `lib/screens/` — All main screens (dashboard, transactions, settings, etc.)
- `lib/models/` — Data models (transaction, category, user)
- `lib/utils/` — Providers, helpers, and animation widgets
- `lib/widgets/` — Custom reusable widgets

---

## Contributing

Pull requests are welcome! For major changes, please open an issue first to discuss what you would like to change.

---

## License

[MIT](LICENSE)

---

## Contact

For questions or support, please open an issue or contact [your email/contact info].
