import { FieldValue, getFirestore } from 'firebase-admin/firestore';
import { HttpsError } from 'firebase-functions/https';

// Stored provider names (plan auth/02). completeProfile maps the token's
// sign_in_provider (`google.com`, `apple.com`) to these.
export type Provider = 'google' | 'apple';

export interface ProfileData {
  // Optional: Apple may give no name (plan auth/03-24).
  name?: string;
  email: string;
  phone: string;
  provider: Provider;
}

// Writes `phone_index/{phone}` + `users/{uid}` in one transaction, so a phone
// can never belong to two users. `phone` must already be validated
// (parseProfile): it is used as a document id.
// The profile is checked first: the same user sending the same phone again
// gets `profile`, not `phone`.
export async function saveProfile(uid: string, profile: ProfileData): Promise<void> {
  const db = getFirestore();
  const userRef = db.doc(`users/${uid}`);
  const phoneRef = db.doc(`phone_index/${profile.phone}`);

  await db.runTransaction(async (tx) => {
    const [userSnap, phoneSnap] = await tx.getAll(userRef, phoneRef);
    if (userSnap.exists) {
      throw new HttpsError('already-exists', 'Profile already exists.', { fields: ['profile'] });
    }
    if (phoneSnap.exists) {
      throw new HttpsError('already-exists', 'Phone already in use.', { fields: ['phone'] });
    }
    // No name → no `name` key at all, never `null` (plan auth/03, P3).
    const { name, ...fields } = profile;
    const userDoc = name === undefined ? fields : { ...fields, name };
    tx.set(phoneRef, { uid });
    tx.set(userRef, { ...userDoc, createdAt: FieldValue.serverTimestamp() });
  });
}
