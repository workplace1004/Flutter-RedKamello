# Red Kamello Admin - Setup Guide

## Firebase Configuration

This admin app connects to the same Firebase project as the main Kamello Network app.

### Android Setup

1. **Add Android App to Firebase Console:**
   - Go to Firebase Console → Project Settings → Your apps
   - Click "Add app" → Select Android
   - Package name: `com.example.red_kamello_admin` (or update to your preferred package name)
   - Download `google-services.json`
   - Place it in `android/app/google-services.json`

2. **Update Package Name (Optional):**
   - If you want a different package name, update:
     - `android/app/build.gradle.kts` → `applicationId`
     - `android/app/src/main/AndroidManifest.xml` → `package`
     - Then re-download `google-services.json` with the new package name

### iOS Setup (if needed)

1. **Add iOS App to Firebase Console:**
   - Go to Firebase Console → Project Settings → Your apps
   - Click "Add app" → Select iOS
   - Bundle ID: `com.kamello.admin` (or your preferred bundle ID)
   - Download `GoogleService-Info.plist`
   - Place it in `ios/Runner/GoogleService-Info.plist`

2. **Update firebase_options.dart:**
   - Run: `flutterfire configure`
   - Select your Firebase project
   - Select the platforms you want to support

## Running the App

```bash
cd red_kamello_admin
flutter pub get
flutter run
```

## Features

### Providers Management Screen
- View all providers
- Search providers by name or email
- Toggle provider active/inactive status
- View provider details (name, email, phone, city, status)

### Products Management Screen
- View all products
- Search products by name or SKU
- Filter by category
- Toggle product active/inactive status
- View product details (name, SKU, category, price, stock, availability)

### Orders Monitoring Screen
- View all orders in real-time
- Filter by status (All, Pending, Preparing, Ready, Delivered)
- Search orders by customer name, order ID, or provider name
- View detailed order information including items, customer details, and status

## Notes

- All screens use real-time Firestore streams for live updates
- The app uses the same Firebase project as the main Kamello Network app
- Make sure Firestore security rules allow admin access to these collections

