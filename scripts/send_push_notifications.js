const admin = require('firebase-admin');

if (!process.env.FIREBASE_SERVICE_ACCOUNT_JSON) {
  console.error('Falta FIREBASE_SERVICE_ACCOUNT_JSON');
  process.exit(1);
}

const serviceAccount = JSON.parse(process.env.FIREBASE_SERVICE_ACCOUNT_JSON);

if (!admin.apps.length) {
  admin.initializeApp({
    credential: admin.credential.cert(serviceAccount),
  });
}

const db = admin.firestore();
const messaging = admin.messaging();

function formatDateKey(date) {
  return date.toISOString().slice(0, 10); // YYYY-MM-DD
}

async function generateInstallmentReminders() {
  const now = new Date();
  const todayKey = formatDateKey(now);
  const startOfToday = new Date(now.getFullYear(), now.getMonth(), now.getDate());
  const threeDaysAhead = new Date(startOfToday.getTime() + 3 * 86400000);

  const usersSnap = await db.collection('users').get();

  for (const userDoc of usersSnap.docs) {
    const uid = userDoc.id;
    const instSnap = await db
      .collection('users')
      .doc(uid)
      .collection('installments')
      .where('status', '==', 'pending')
      .get();

    for (const instDoc of instSnap.docs) {
      const inst = instDoc.data();
      if (!inst.dueDate || typeof inst.dueDate.toDate !== 'function') continue;

      const dueDate = inst.dueDate.toDate();
      const dueDay = new Date(dueDate.getFullYear(), dueDate.getMonth(), dueDate.getDate());
      const diffDays = Math.round((dueDay - startOfToday) / 86400000);

      let title = null;
      let body = null;

      if (diffDays < 0) {
        title = 'Cuota Vencida';
        body = `Tu ${inst.title || 'cuota'} está vencida. Realiza tu pago para evitar retrasos.`;
      } else if (diffDays === 0) {
        title = 'Cuota Vence Hoy';
        body = `Hoy vence tu ${inst.title || 'cuota'} en NESO.`;
      } else if (diffDays <= 3 && dueDay <= threeDaysAhead) {
        title = 'Cuota Próxima a Vencer';
        body = `Tu ${inst.title || 'cuota'} vence en ${diffDays} día(s).`;
      }

      if (!title || !body) continue;

      const reminderKey = `${instDoc.id}_${todayKey}`;
      const existing = await db
        .collection('users')
        .doc(uid)
        .collection('notifications')
        .where('reminderKey', '==', reminderKey)
        .limit(1)
        .get();

      if (existing.empty) {
        await db
          .collection('users')
          .doc(uid)
          .collection('notifications')
          .add({
            title,
            body,
            type: 'installment_reminder',
            reminderKey,
            read: false,
            pushSent: false,
            createdAt: admin.firestore.FieldValue.serverTimestamp(),
          });
      }
    }
  }
}

async function sendPendingPushNotifications() {
  const usersSnap = await db.collection('users').get();

  for (const userDoc of usersSnap.docs) {
    const uid = userDoc.id;
    const userData = userDoc.data() || {};

    const tokensSet = new Set();
    if (Array.isArray(userData.fcmTokens)) {
      for (const t of userData.fcmTokens) {
        if (typeof t === 'string' && t.trim()) tokensSet.add(t.trim());
      }
    }
    if (typeof userData.fcmToken === 'string' && userData.fcmToken.trim()) {
      tokensSet.add(userData.fcmToken.trim());
    }

    const pendingSnap = await db
      .collection('users')
      .doc(uid)
      .collection('notifications')
      .where('pushSent', '==', false)
      .get();

    if (pendingSnap.empty) continue;

    const tokens = Array.from(tokensSet);

    for (const notifDoc of pendingSnap.docs) {
      const notif = notifDoc.data();
      const title = String(notif.title || 'NESO');
      const body = String(notif.body || '');

      if (tokens.length === 0) {
        await notifDoc.ref.update({
          pushSent: true,
          pushSkippedReason: 'no_fcm_token',
          pushSentAt: admin.firestore.FieldValue.serverTimestamp(),
        });
        continue;
      }

      const invalidTokens = [];

      for (const token of tokens) {
        try {
          await messaging.send({
            token,
            notification: { title, body },
            data: {
              type: String(notif.type || 'general'),
              status: String(notif.status || ''),
              notificationId: notifDoc.id,
            },
            android: {
              priority: 'high',
              notification: {
                channelId: 'neso_wallet_channel',
                sound: 'default',
              },
            },
          });
        } catch (err) {
          const code = err && err.code ? String(err.code) : '';
          if (
            code.includes('registration-token-not-registered') ||
            code.includes('invalid-registration-token')
          ) {
            invalidTokens.push(token);
          } else {
            console.error(`Error enviando push a ${uid}:`, err);
          }
        }
      }

      if (invalidTokens.length > 0) {
        await userDoc.ref.update({
          fcmTokens: admin.firestore.FieldValue.arrayRemove(...invalidTokens),
        });
      }

      await notifDoc.ref.update({
        pushSent: true,
        pushSentAt: admin.firestore.FieldValue.serverTimestamp(),
      });
    }
  }
}

async function main() {
  await generateInstallmentReminders();
  await sendPendingPushNotifications();
  console.log('Notificaciones procesadas correctamente.');
}

main().catch((err) => {
  console.error(err);
  process.exit(1);
});
    
