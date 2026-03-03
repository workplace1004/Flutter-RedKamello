const { onRequest, onCall } = require('firebase-functions/v2/https');
const { onDocumentCreated } = require('firebase-functions/v2/firestore');
const { defineSecret } = require('firebase-functions/params');
const admin = require('firebase-admin');
const https = require('https');

admin.initializeApp();

/**
 * Callable: createProviderUser
 * Creates a Firebase Auth user for a new provider (email + password '123123').
 * Called by super admin when registering a provider so the current user is not replaced.
 * Caller must be authenticated.
 */
exports.createProviderUser = onCall(async (request) => {
  if (!request.auth) {
    throw new Error('No autorizado');
  }
  const email = request.data?.email;
  if (!email || typeof email !== 'string' || !email.trim()) {
    throw new Error('Email requerido');
  }
  const normalizedEmail = email.trim().toLowerCase();
  const defaultPassword = '123123';
  try {
    await admin.auth().createUser({
      email: normalizedEmail,
      password: defaultPassword,
      emailVerified: false,
    });
    return { created: true };
  } catch (err) {
    if (err.code === 'auth/email-already-exists') {
      return { created: false, reason: 'email-already-exists' };
    }
    throw err;
  }
});

/**
 * Callable: getDashboardSummary
 * Used by Kamello Dashboard (Next.js). Returns totals and recent orders.
 * CORS is handled automatically for callable functions.
 */
exports.getDashboardSummary = onCall(async (request) => {
  const db = admin.firestore();
  const ordersSnap = await db.collection('orders').orderBy('createdAt', 'desc').limit(10).get();
  const suppliersSnap = await db.collection('providers').get();
  let totalRevenue = 0;
  const recentOrders = [];
  ordersSnap.forEach((doc) => {
    const d = doc.data();
    const amount = typeof d.amount === 'number' ? d.amount : 0;
    totalRevenue += amount;
    recentOrders.push({
      id: doc.id,
      supplier: d.supplier ?? d.providerId ?? '',
      amount,
      status: d.status ?? 'pending',
      createdAt: d.createdAt?.toDate?.()?.toISOString?.() ?? null,
    });
  });
  const allOrdersSnap = await db.collection('orders').get();
  let grandTotalRevenue = 0;
  allOrdersSnap.forEach((doc) => {
    const d = doc.data();
    grandTotalRevenue += typeof d.amount === 'number' ? d.amount : 0;
  });
  return {
    totalOrders: allOrdersSnap.size,
    totalRevenue: grandTotalRevenue,
    totalSuppliers: suppliersSnap.size,
    recentOrders,
  };
});

// Tiendanube OAuth: client_id from app; client_secret via Firebase params (future-proof, no deprecation).
const TIENDANUBE_CLIENT_ID = '26744';
const TIENDANUBE_TOKEN_URL = 'www.tiendanube.com';

// Secret set with: firebase functions:secrets:set TIENDANUBE_CLIENT_SECRET
const TIENDANUBE_CLIENT_SECRET = defineSecret('TIENDANUBE_CLIENT_SECRET');

/**
 * Cloud Function (v2): Tiendanube OAuth callback
 *
 * Redirect URL in Partner Dashboard must be exactly:
 *   https://us-central1-kamello.cloudfunctions.net/oauthCallback
 *
 * Flow:
 * 1. User completes OAuth in browser; Tiendanube redirects here with ?code=...&state=...
 * 2. We exchange code for access token (POST to Tiendanube).
 * 3. We write to Firestore stores/{state} so the Flutter app stream updates (Store Connected).
 *
 * Set the secret once: firebase functions:secrets:set TIENDANUBE_CLIENT_SECRET
 */
exports.oauthCallback = onRequest(
  { secrets: [TIENDANUBE_CLIENT_SECRET] },
  async (req, res) => {
    const code = req.query.code;
    const state = req.query.state;

    if (!code) {
      res.status(400).send(htmlPage('Error', 'Missing authorization code. Try connecting again from the app.'));
      return;
    }
    if (!state) {
      res.status(400).send(htmlPage('Error', 'Missing state. Try connecting again from the app.'));
      return;
    }

    const clientSecret = TIENDANUBE_CLIENT_SECRET.value();
    if (!clientSecret) {
      console.error('TIENDANUBE_CLIENT_SECRET not set');
      res.status(500).send(htmlPage('Configuration Error', 'OAuth is not configured. Please contact support.'));
      return;
    }

    try {
      const tokenBody = JSON.stringify({
        client_id: TIENDANUBE_CLIENT_ID,
        client_secret: clientSecret,
        grant_type: 'authorization_code',
        code: code,
      });

      const tokenResult = await postJson(TIENDANUBE_TOKEN_URL, '/apps/authorize/token', tokenBody);
      const userId = tokenResult.user_id || tokenResult.store_id;
      const accessToken = tokenResult.access_token;

      const db = admin.firestore();
      const storeRef = db.collection('stores').doc(state);
      // Token only in store_credentials (server use only); app reads only stores/{state}
      const credsRef = db.collection('store_credentials').doc(state);

      await storeRef.set({
        isConnected: true,
        connectedAt: admin.firestore.FieldValue.serverTimestamp(),
        storeId: userId || null,
        accessTokenLastRefresh: admin.firestore.FieldValue.serverTimestamp(),
      }, { merge: true });

      if (accessToken) {
        await credsRef.set({
          accessToken: accessToken,
          storeId: userId || null,
          updatedAt: admin.firestore.FieldValue.serverTimestamp(),
        }, { merge: true });
      }

      res.status(200).send(htmlPage(
        'Store connected',
        'Your Tiendanube store is now connected. You can close this window and return to the app.'
      ));
    } catch (e) {
      console.error('OAuth callback error:', e);
      res.status(500).send(htmlPage(
        'Connection failed',
        'We could not complete the connection. Please try again from the app.'
      ));
    }
  }
);

function postJson(host, path, body) {
  return new Promise((resolve, reject) => {
    const data = Buffer.from(body, 'utf8');
    const opts = {
      host,
      path,
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        'Content-Length': data.length,
      },
    };
    const req = https.request(opts, (res) => {
      let raw = '';
      res.on('data', (chunk) => { raw += chunk; });
      res.on('end', () => {
        try {
          const parsed = JSON.parse(raw);
          if (res.statusCode >= 400) reject(new Error(parsed.error_description || raw || 'Token request failed'));
          else resolve(parsed);
        } catch (_) {
          reject(new Error(raw || 'Invalid response'));
        }
      });
    });
    req.on('error', reject);
    req.write(data);
    req.end();
  });
}

function htmlPage(title, message) {
  return `<!DOCTYPE html><html><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>${title}</title></head><body style="font-family:system-ui,sans-serif;max-width:480px;margin:2rem auto;padding:1rem;text-align:center"><h1>${title}</h1><p>${message}</p></body></html>`;
}

/**
 * Cloud Function (v2): Send push notification when new order is created
 *
 * Trigger: onCreate on orders collection
 *
 * Logic:
 * - Get providerId from order
 * - Fetch provider document
 * - Get fcmToken
 * - Send high priority push notification with sound
 * - Include orderId in payload
 */
exports.onOrderCreated = onDocumentCreated('orders/{orderId}', async (event) => {
  const snapshot = event.data;
  if (!snapshot) return null;
  const orderData = snapshot.data();
  const orderId = event.params.orderId;
    const providerId = orderData.providerId;

    if (!providerId) {
      console.error('No providerId found in order');
      return null;
    }

    try {
      // Fetch provider document
      const providerDoc = await admin
        .firestore()
        .collection('providers')
        .doc(providerId)
        .get();

      if (!providerDoc.exists) {
        console.error('Provider not found:', providerId);
        return null;
      }

      const providerData = providerDoc.data();
      const fcmToken = providerData?.fcmToken;

      if (!fcmToken) {
        console.log('No FCM token found for provider:', providerId);
        return null;
      }

      // Prepare notification payload
      const message = {
        token: fcmToken,
        notification: {
          title: 'Nuevo Pedido',
          body: `Nuevo pedido de ${orderData.customerName || 'cliente'}`,
        },
        data: {
          orderId: orderId,
          providerId: providerId,
          type: 'new_order',
        },
        android: {
          priority: 'high',
          notification: {
            sound: 'default',
            channelId: 'orders_channel',
          },
        },
        apns: {
          payload: {
            aps: {
              sound: 'default',
              badge: 1,
            },
          },
        },
      };

      // Send notification
      const response = await admin.messaging().send(message);
      console.log('Notification sent successfully:', response);
      return response;
    } catch (error) {
      console.error('Error sending notification:', error);
      return null;
    }
  }
);

