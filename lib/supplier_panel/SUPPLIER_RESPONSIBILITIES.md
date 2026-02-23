# Supplier Panel - Responsibilities & Restrictions

## ✅ Supplier CAN Do

### 1️⃣ Process Orders
- **Receive orders in real time** - Dashboard shows only their own orders
- **Accept and prepare orders** - Can change order status through valid transitions
- **Change status correctly** - Strict status flow: `pending → preparing → ready → delivered`
- **Mark orders delivered** - Final status transition
- **They control only their own orders** - All queries filtered by `providerId`

### 2️⃣ Manage Inventory
- **Increase stock** - Increment stock for assigned products
- **Decrease stock** - Decrement stock (prevents negative stock)
- **Disable a product** - Toggle `isAvailable = false` manually
- **Re-enable a product** - Toggle `isAvailable = true` manually
- **They can only manage what is assigned to them** - All stock operations verify `providerId`

### 3️⃣ Control Store Availability
- **Open store** - Toggle `isOpen = true` in Settings
- **Close store temporarily** - Toggle `isOpen = false` in Settings
- **If closed: Customers cannot place orders** - Warning displayed in dashboard

### 4️⃣ Contact Customers
- **Call customer from order detail** - Phone call button using `url_launcher`
- **Clarify address or issue** - Access customer phone number from order details

---

## ❌ Supplier CANNOT Do

### System-Level Operations
- ❌ **Create new suppliers** - No UI or functionality for this
- ❌ **Set commission rate** - `commissionRate` is read-only in provider model
- ❌ **Create global products** - No product creation functionality
- ❌ **Assign products** - No product assignment functionality
- ❌ **View other suppliers** - All queries filtered by current `providerId`
- ❌ **View global analytics** - Dashboard only shows their own orders
- ❌ **Modify system settings** - Only store open/close toggle available

---

## 🔒 Security Implementation

### Order Repository
- `watchActiveOrders(providerId)` - Filters by `providerId`
- `getOrderById(orderId, providerId)` - Verifies order belongs to provider
- `updateOrderStatus(orderId, newStatus, providerId)` - Verifies ownership before update

### Stock Repository
- `watchProducts(providerId)` - Filters by `providerId`
- `incrementStock(productId, providerId)` - Verifies ownership before update
- `decrementStock(productId, providerId)` - Verifies ownership before update
- `toggleAvailability(productId, value, providerId)` - Verifies ownership before update

### Provider Repository
- `toggleStoreStatus(providerId, isOpen)` - Only updates own provider document

---

## 📋 Data Access Rules

1. **Orders**: Suppliers can only view/update orders where `order.providerId == currentProviderId`
2. **Products**: Suppliers can only view/update products where `product.providerId == currentProviderId`
3. **Provider Data**: Suppliers can only update their own provider document (name, email, isOpen, etc.)
4. **No Global Access**: Suppliers cannot access:
   - `products` collection (global products)
   - `providers` collection (other providers)
   - `orders` collection (other providers' orders)
   - System configuration collections

---

## 🛡️ Firestore Security Rules

The supplier panel relies on Firestore security rules to enforce these restrictions at the database level. See `firestore_supplier_panel.rules` for complete rule definitions.

---

## 📝 Notes

- All repository methods include `providerId` parameter for security validation
- UI components automatically filter data by current provider
- No admin or system-level features are exposed to suppliers
- Commission rates and product assignments are managed by super admin only

