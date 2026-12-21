import { initializeApp } from 'firebase-admin/app';
import { getFirestore } from 'firebase-admin/firestore';
import { logger, setGlobalOptions } from 'firebase-functions';
import { onCall } from 'firebase-functions/https';
import { onSchedule } from 'firebase-functions/scheduler';

import { handleDeleteAddress } from './address/delete-address.js';
import { handleSaveAddress } from './address/save-address.js';
import { handleCompleteProfile } from './auth/complete-profile.js';
import { handlePreviewCart } from './cart/preview-cart.js';
import { handleCheckoutOptions } from './checkout/checkout-options.js';
import { resetSoldOut as clearSoldOut } from './menu/reset-sold-out.js';
import { handleCancelWaitingOrder } from './orders/cancel-waiting-order.js';
import { handleChangePayment } from './orders/change-payment.js';
import { endHolds as cancelOverHolds } from './orders/end-holds.js';
import { handlePlaceOrder } from './orders/place-order.js';
import { handleStartReceiptUpload } from './orders/start-receipt-upload.js';
import { handleSubmitReceipt } from './orders/submit-receipt.js';

// Admin SDK for all functions. Functions are exported from here as epics add them.
initializeApp();

// Every function: region = Firestore location (plan auth/02, B1) and at most 10 instances,
// so a script calling an unauthenticated callable in a loop cannot scale cost without limit (B6).
// Must run before any function is defined: options are read when the function is created.
setGlobalOptions({ region: 'europe-west1', maxInstances: 10 });

export const completeProfile = onCall((request) =>
  handleCompleteProfile(request.data, request.auth),
);

export const previewCart = onCall((request) => handlePreviewCart(request.data, request.auth));

export const saveAddress = onCall((request) => handleSaveAddress(request.data, request.auth));

export const deleteAddress = onCall((request) =>
  handleDeleteAddress(request.data, request.auth),
);

export const checkoutOptions = onCall((request) =>
  handleCheckoutOptions(request.data, request.auth, new Date()),
);

export const placeOrder = onCall((request) => handlePlaceOrder(request.data, request.auth, new Date()));

export const startReceiptUpload = onCall((request) =>
  handleStartReceiptUpload(request.data, request.auth, new Date()),
);

export const submitReceipt = onCall((request) =>
  handleSubmitReceipt(request.data, request.auth, new Date()),
);

export const changePayment = onCall((request) =>
  handleChangePayment(request.data, request.auth, new Date()),
);

export const cancelWaitingOrder = onCall((request) =>
  handleCancelWaitingOrder(request.data, request.auth, new Date()),
);

// Every night at 03:00 Cairo time (plan menu/01, D3). The count shows the run in the function logs.
export const resetSoldOut = onSchedule({ schedule: '0 3 * * *', timeZone: 'Africa/Cairo' }, async () => {
  const cleared = await clearSoldOut(getFirestore());
  logger.info('resetSoldOut done', { cleared });
});

// Every minute (plan checkout_payment/03 task 09). Most runs find nothing and log nothing.
export const endHolds = onSchedule('* * * * *', async () => {
  const cancelled = await cancelOverHolds(getFirestore(), new Date());
  if (cancelled > 0) logger.info('endHolds done', { cancelled });
});
