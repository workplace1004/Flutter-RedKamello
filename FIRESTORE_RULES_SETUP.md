# Firestore Security Rules Setup

## 🚨 IMPORTANT: Deploy Firestore Rules

The Firestore security rules have been created in `firestore.rules`. You **MUST** deploy these rules to Firebase for the admin app to work properly.

## Deployment Steps

### Option 1: Using Firebase Console (Recommended for initial setup)

1. Go to [Firebase Console](https://console.firebase.google.com/)
2. Select your project: **kamello**
3. Navigate to **Firestore Database** → **Rules** tab
4. Copy the contents of `firestore.rules`
5. Paste into the Firebase Console rules editor
6. Click **Publish**

### Option 2: Using Firebase CLI

```bash
# Make sure you're in the admin project directory
cd red_kamello_admin

# Deploy rules
firebase deploy --only firestore:rules
```

## Current Rules

The rules allow:
- ✅ **Authenticated users** to read/write `providers` collection
- ✅ **Authenticated users** to read/write `orders` collection
- ✅ **Authenticated users** to read/write `products` collection
- ✅ **Authenticated users** to read/write their own `users` document
- ✅ Access to `order_status_history` subcollection

## ⚠️ Security Note

These rules are **permissive** for development. For production, you should refine them based on user roles:

```javascript
// Example refined rules (for future implementation)
match /orders/{orderId} {
  // Only admins can read all orders
  allow read: if request.auth != null && 
    get(/databases/$(database)/documents/users/$(request.auth.uid)).data.role == 'admin';
  
  // Providers can only read their own orders
  allow read: if request.auth != null && 
    resource.data.providerId == get(/databases/$(database)/documents/users/$(request.auth.uid)).data.providerId;
}
```

## Testing Rules

After deploying, test the rules using the Firebase Console Rules Playground or by running the admin app.

