const functions = require('firebase-functions');
const admin = require('firebase-admin');

admin.initializeApp();

/**
 * Cloud Function: Send push notification when new order is created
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
exports.onOrderCreated = functions.firestore
  .document('orders/{orderId}')
  .onCreate(async (snapshot, context) => {
    const orderData = snapshot.data();
    const orderId = context.params.orderId;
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
  });

