# Super Admin Panel - Responsibilities & Restrictions

## 🎯 What Is a Super Admin?

The Super Admin owns the platform. They do not operate a store. They manage the entire marketplace.

**Think:** Uber Eats corporate team.

---

## ✅ Super Admin CAN Do

### 1️⃣ Manage Suppliers

- **Create supplier** - Add new suppliers via `ProvidersManagementScreen`
- **Edit supplier info** - Update name, email, phone, address, city, zone, commission rate
- **Disable supplier** - Toggle `isActive` status to prevent login
- **Assign zone** - Set `deliveryZone` for supplier
- **Set commission rate** - Configure `commissionRate` per supplier
- **Force close store** - Toggle `isOpen` to force close a supplier's store

**Location:** `lib/screens/providers_management_screen.dart`

**Features:**
- Add Provider dialog with all fields including `deliveryZone` and `commissionRate`
- Edit Provider dialog with full update capabilities
- "Abrir Tienda/Forzar Cierre" menu option to toggle `isOpen`
- "Activar/Desactivar" menu option to toggle `isActive`

### 2️⃣ Manage Global Product Catalog

- **Create product** - Add new products to master catalog
- **Edit product** - Update product details, images, prices
- **Disable product** - Toggle product active status
- **Assign products to suppliers** - Assign individual products to one or more suppliers
- **Mass assign products** - Assign products by zone (auto-selects all providers in zone)

**Location:** `lib/screens/master_product_catalog_screen.dart`

**Features:**
- Add/Edit Master Product dialogs
- "Asignar a Proveedores" menu option opens assignment dialog
- Assignment dialog supports:
  - **Zone-based assignment:** Select a zone to auto-assign to all providers in that zone
  - **Individual assignment:** Select specific providers via checkboxes
  - Batch creation of `provider_products` entries

### 3️⃣ Monitor Operations

- **See all active orders** - View all orders across all suppliers
- **Filter by zone** - Filter orders by delivery zone
- **Filter by supplier** - Filter orders by provider
- **Filter by status** - Filter orders by order status (pending, preparing, ready, delivered, cancelled)
- **Monitor real-time activity** - Real-time stream of all orders
- **Search orders** - Search by customer name, provider name, order ID, phone, zone

**Location:** `lib/screens/all_orders_screen.dart`

**Features:**
- Real-time `StreamBuilder` showing all orders
- Filter dialog with provider, zone, and status filters
- Search box for quick order lookup
- Order detail view with full information
- **Read-only access** - No order status modification

### 4️⃣ Configure Business Rules

- **Commission percentage** - Set default commission rate in platform settings
- **Global settings** - Configure delivery fees, tax rates, minimum order values
- **Marketplace configuration** - Platform-wide business rules

**Location:** `lib/screens/business_configuration_screen.dart`

**Features:**
- Global settings stored in `platform_settings/global` collection
- Fields:
  - `defaultCommissionRate` - Default commission percentage
  - `deliveryFee` - Standard delivery fee
  - `taxRate` - Tax percentage
  - `minOrderValue` - Minimum order value

### 5️⃣ Dashboard & Analytics

- **View platform-wide analytics** - Charts and graphs showing:
  - Total orders
  - Orders by status
  - Orders by day
  - Provider statistics
  - Product statistics
  - Revenue trends

**Location:** `lib/screens/super_admin_dashboard_screen.dart`

**Features:**
- Real-time dashboard with multiple chart types
- Summary cards for key metrics
- Visual data representation

---

## ❌ Super Admin CANNOT Do

### Daily Operations (Supplier Responsibilities)

- ❌ **Prepare orders** - Suppliers handle order preparation
- ❌ **Change order status manually** - Order status changes are supplier-only operations
  - Exception: Emergency situations (future feature may be added with proper authorization)
- ❌ **Adjust stock for supplier** - Stock management is supplier responsibility
- ❌ **Interfere in daily operations** - Super admin supervises, does not operate

### Access Restrictions

- ❌ **No access to supplier panel** - Super admin cannot access supplier-specific stock management
- ❌ **No direct order processing** - Orders are processed by suppliers through their panel
- ❌ **No stock manipulation** - Cannot increment/decrement supplier product stock

---

## 🔒 Security & Access Control

### Data Access

1. **Full Read Access:**
   - All providers (`providers` collection)
   - All products (`products` collection)
   - All orders (`orders` collection)
   - Platform settings (`platform_settings` collection)

2. **Full Write Access:**
   - Create/Update/Delete providers
   - Create/Update/Delete products
   - Create/Update platform settings
   - Create `provider_products` assignments

3. **Restricted Access:**
   - Cannot modify order status (supplier-only operation)
   - Cannot modify supplier stock (supplier-only operation)

### Implementation Details

- **Order Status:** `all_orders_screen.dart` is read-only, no status update functionality
- **Stock Management:** No UI or functionality for stock manipulation in admin panel
- **Supplier Panel:** Separate authentication and UI for suppliers

---

## 📋 Feature Checklist

### Supplier Management ✅
- [x] Create supplier
- [x] Edit supplier
- [x] Delete supplier
- [x] Disable/Enable supplier
- [x] Assign delivery zone
- [x] Set commission rate
- [x] Force close/open store
- [x] View supplier details

### Product Management ✅
- [x] Create product
- [x] Edit product
- [x] Delete product
- [x] Disable/Enable product
- [x] Assign product to suppliers
- [x] Mass assign by zone
- [x] View product details

### Order Monitoring ✅
- [x] View all orders
- [x] Filter by provider
- [x] Filter by zone
- [x] Filter by status
- [x] Search orders
- [x] View order details
- [x] Real-time updates

### Business Configuration ✅
- [x] Set default commission rate
- [x] Configure delivery fees
- [x] Set tax rates
- [x] Configure minimum order value
- [x] Save platform settings

### Dashboard & Analytics ✅
- [x] View total orders
- [x] View orders by status
- [x] View orders by day
- [x] View provider statistics
- [x] View product statistics
- [x] View revenue trends

---

## 🚨 Emergency Procedures

### Force Close Store
- **Location:** Providers Management → Menu → "Abrir Tienda/Forzar Cierre"
- **Use Case:** Emergency situations where a supplier's store must be closed immediately
- **Effect:** Customers cannot place orders from that supplier

### Disable Supplier
- **Location:** Providers Management → Menu → "Activar/Desactivar"
- **Use Case:** Suspend supplier access to the platform
- **Effect:** Supplier cannot log in, store is hidden from marketplace

---

## 📝 Notes

- Super admin should **supervise** operations, not perform them
- Order processing is **supplier responsibility**
- Stock management is **supplier responsibility**
- Super admin **monitors** and **configures**, suppliers **operate**
- All changes are logged with timestamps in Firestore
- Real-time updates ensure super admin sees current state immediately

---

## 🔄 Future Enhancements (If Needed)

### Emergency Order Status Change
If emergency order status changes are needed in the future:
- Add a special "Emergency" mode toggle
- Require confirmation dialog with reason
- Log emergency changes separately
- Notify supplier of emergency status change

### Bulk Operations
- Bulk assign products to multiple suppliers
- Bulk update supplier settings
- Bulk export/import functionality

