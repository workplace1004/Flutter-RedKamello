# All Orders Screen - Real-Time Monitoring

## Overview

The `AllOrdersScreen` provides comprehensive real-time monitoring of all orders in the system with advanced filtering capabilities.

## Features

### ✅ Real-Time Updates
- Uses Firestore streams for live order updates
- Automatically refreshes when orders are created, updated, or deleted
- No manual refresh needed

### 🔍 Advanced Filtering
- **Provider Filter**: Filter orders by specific provider
- **Zone Filter**: Filter orders by delivery zone
- **Status Filter**: Filter orders by status (Pending, Preparing, Ready, Delivered, Cancelled)
- Multiple filters can be applied simultaneously
- Active filters displayed as chips with clear option

### 📊 Order Display
- **Card View**: Each order displayed as an expandable card
- **Status Badge**: Color-coded status indicator
- **Quick Info**: Customer name, provider, zone, date, total
- **Detailed View**: Expandable section with full order details:
  - Order ID
  - Customer information (name, phone, address)
  - Provider information
  - Delivery zone
  - Status
  - Total amount
  - Creation and update timestamps
  - Complete product list with quantities and prices

### 🎨 UI Features
- Pull-to-refresh functionality
- Empty state messages
- Error handling with retry option
- Loading indicators
- Color-coded status badges
- Responsive design

## System Flow

```
Customer places order
    ↓
Firestore creates order document
    ↓
Cloud Function triggers (onOrderCreated)
    ↓
FCM sends push notification to provider
    ↓
Order appears instantly in provider dashboard
    ↓
Provider updates order status
    ↓
Status change logged in order_status_history
    ↓
Stock decremented (if applicable)
    ↓
Admin sees everything live in AllOrdersScreen
```

## Usage

### Accessing the Screen
The screen is accessible via the bottom navigation bar in the admin app (Pedidos tab).

### Applying Filters
1. Click the filter icon (🔍) in the app bar
2. Select desired filters from dropdowns:
   - **Proveedor**: Choose a specific provider or "Todos"
   - **Zona de Entrega**: Choose a delivery zone or "Todas"
   - **Estado**: Choose an order status or "Todos"
3. Click "Aplicar" to apply filters
4. Active filters appear as chips below the app bar
5. Click X on any chip to remove that filter
6. Click "Limpiar" to remove all filters

### Viewing Order Details
- Tap any order card to expand and view full details
- Tap again to collapse

## Technical Implementation

### OrderRepository
- `watchAllOrders()`: Main method that streams filtered orders
- `getProviderIds()`: Gets all unique provider IDs from orders
- `getDeliveryZones()`: Gets all unique delivery zones
- `getProviderNames()`: Maps provider IDs to names

### Order Model
- Supports both English and Spanish status names
- Includes delivery zone field
- Maps Firestore documents to Dart objects

### Real-Time Updates
Uses Firestore `snapshots()` for real-time updates:
```dart
Stream<List<Pedido>> watchAllOrders({...}) {
  Query query = _firestore.collection('orders');
  // Apply filters...
  return query.snapshots().map((snapshot) {
    return snapshot.docs.map((doc) => Pedido.desdeFirestore(doc)).toList();
  });
}
```

## Firestore Security Rules

⚠️ **IMPORTANT**: Deploy the Firestore rules before using the app!

Rules are in `firestore.rules` and allow:
- Authenticated users to read/write orders
- Authenticated users to read/write providers
- Authenticated users to read/write products

See `FIRESTORE_RULES_SETUP.md` for deployment instructions.

## Future Enhancements

- [ ] Export orders to CSV/Excel
- [ ] Order statistics and analytics
- [ ] Bulk status updates
- [ ] Order search by customer name/phone
- [ ] Date range filtering
- [ ] Order priority indicators
- [ ] Provider performance metrics

