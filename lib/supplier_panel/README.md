# Supplier Panel - Flutter App

Daily operations app for suppliers/providers to manage their store.

## Features

### ✅ A. Authentication & Security

- **Login**: Firebase Auth email/password authentication
- **Secure Token Storage**: Uses `flutter_secure_storage` for secure token storage
- **Auto-login**: Automatically logs in if valid token exists
- **Logout**: Secure logout with token cleanup
- **Block Inactive**: Prevents login if provider `isActive = false`

### ✅ B. Real-Time Order Management

#### 1️⃣ Orders Dashboard
- Real-time stream of orders
- Shows only: `pending`, `preparing`, `ready`
- Priority sorting:
  - `pending` first (priority 1)
  - `preparing` second (priority 2)
  - `ready` third (priority 3)

#### 2️⃣ Strict Status Flow
- Allowed transitions only:
  - `Pending → Preparing → Ready → Delivered`
- Prevents:
  - Skipping states
  - Going backwards
- Logs status history in Firestore subcollection

#### 3️⃣ Order Detail Screen
- Shows:
  - Customer name
  - Phone number (with call button)
  - Products list
  - Total amount
  - Created time
  - Current status
- Actions:
  - Call customer button
  - Next state button (only shows valid next state)

#### 4️⃣ Push Notifications
- Push notification when new order created
- Sound alert
- Foreground popup
- Background message handling

### ✅ C. Stock & Availability

#### 1️⃣ Stock Control
- `+` and `-` buttons for stock management
- Prevents negative stock
- Auto `isAvailable = false` if `stock = 0`

#### 2️⃣ Product Availability Switch
- Toggle product ON/OFF manually
- Prevents activation if stock = 0

#### 3️⃣ Store Open / Close Switch
- Toggle store status
- If closed:
  - Customers cannot place orders
  - Provider hidden from marketplace

## Project Structure

```
lib/supplier_panel/
├── main.dart                          # App entry point
├── auth/
│   ├── auth_service.dart             # Authentication service
│   └── login_screen.dart             # Login UI
├── models/
│   ├── supplier_provider_model.dart   # Provider model
│   ├── supplier_order_model.dart     # Order model with status flow
│   └── supplier_product_model.dart   # Product model
├── screens/
│   ├── supplier_dashboard_screen.dart # Main dashboard
│   ├── order_detail_screen.dart      # Order details & actions
│   └── stock_management_screen.dart   # Stock management
├── services/
│   ├── order_service.dart            # Order operations
│   └── notification_service.dart     # Push notifications
└── utils/
    └── toast_helper.dart             # Toast messages
```

## Usage

### Running the Supplier Panel

The supplier panel is integrated into the main app. To run it separately, you would need to:

1. Create a separate entry point or
2. Add a route to switch between admin and supplier panels

### Authentication Flow

1. Provider enters email and password
2. System checks if provider exists in `providers` collection
3. Verifies `isActive = true`
4. Stores secure token
5. Subscribes to provider-specific notifications
6. Loads provider data

### Order Status Flow

The system enforces strict status transitions:

```
Pending → Preparing → Ready → Delivered
```

- Cannot skip states
- Cannot go backwards
- Each transition is logged in `order_status_history` subcollection

### Stock Management

- Products are from `provider_products` collection
- Stock can be increased/decreased with buttons
- If stock reaches 0, product is automatically set to unavailable
- Manual availability toggle (only if stock > 0)

## Firestore Collections Used

- `providers` - Provider information
- `orders` - Order data
- `order_status_history` - Status change logs (subcollection)
- `provider_products` - Products assigned to provider

## Permissions Required

- **Android**: `android.permission.INTERNET`, `android.permission.POST_NOTIFICATIONS`
- **iOS**: Notification permissions requested at runtime

## Security Notes

- Tokens stored securely with `flutter_secure_storage`
- Provider must be active to login
- Order status transitions are validated server-side (should be)
- Provider can only see their own orders (filtered by `providerId`)

## Future Enhancements

- [ ] Order history screen
- [ ] Analytics dashboard
- [ ] Product image upload
- [ ] Custom notification sounds
- [ ] Offline support
- [ ] Order search/filter

