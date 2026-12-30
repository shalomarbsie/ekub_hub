// Automated Firestore Security Rules tests for Ekub Hub invitations and
// pending member join requests.
//
// Requires the Firebase Emulator Suite and @firebase/rules-unit-testing:
//   npm install --no-save @firebase/rules-unit-testing firebase
//   firebase emulators:exec --only firestore --project ekub-hub-ab37a \
//     "node --test test/firestore_rules/firestore_rules_test.mjs"

import assert from 'node:assert/strict';
import fs from 'node:fs';
import { after, before, beforeEach, describe, it } from 'node:test';
import {
  assertFails,
  assertSucceeds,
  initializeTestEnvironment,
} from '@firebase/rules-unit-testing';
import {
  Timestamp,
  collection,
  doc,
  getDoc,
  getDocs,
  setDoc,
  writeBatch,
} from 'firebase/firestore';

const PROJECT_ID = 'ekub-hub-ab37a';
const ORG_UID = 'uid-organizer';
const PROSPECT_UID = 'uid-prospect';
const EQUB_ID = 'equb-test';
const INVITE_CODE = 'JOIN01';

let testEnv;

before(async () => {
  testEnv = await initializeTestEnvironment({
    projectId: PROJECT_ID,
    firestore: {
      rules: fs.readFileSync('firestore.rules', 'utf8'),
    },
  });
});

beforeEach(async () => {
  await testEnv.clearFirestore();
  await testEnv.withSecurityRulesDisabled(async (context) => {
    const db = context.firestore();
    await setDoc(doc(db, 'equbs', EQUB_ID), {
      title: 'Test Equb',
      description: 'Weekly test rules.',
      contributionAmount: 1000,
      frequency: 'weekly',
      memberLimit: 5,
      organizerId: ORG_UID,
      memberUids: [ORG_UID],
      inviteCode: INVITE_CODE,
      createdAt: Timestamp.fromDate(new Date('2026-12-30T00:00:00Z')),
    });
    await setDoc(doc(db, 'equbs', EQUB_ID, 'memberships', ORG_UID), {
      equbId: EQUB_ID,
      userId: ORG_UID,
      displayName: 'Organizer',
      role: 'organizer',
      status: 'active',
      joinedAt: Timestamp.fromDate(new Date('2026-12-30T00:00:00Z')),
    });
    await setDoc(doc(db, 'invitations', INVITE_CODE), {
      equbId: EQUB_ID,
      inviteCode: INVITE_CODE,
      qrPayload: `ekubhub://join?code=${INVITE_CODE}`,
      equbTitle: 'Test Equb',
      contributionAmount: 1000,
      frequency: 'weekly',
      memberLimit: 5,
    });
  });
});

after(async () => {
  await testEnv.cleanup();
});

describe('/invitations/{inviteCode}', () => {
  it('allows get for signed-in users and denies unauthenticated get', async () => {
    const prospectDb = testEnv.authenticatedContext(PROSPECT_UID).firestore();
    await assertSucceeds(getDoc(doc(prospectDb, 'invitations', INVITE_CODE)));

    const unauthDb = testEnv.unauthenticatedContext().firestore();
    await assertFails(getDoc(doc(unauthDb, 'invitations', INVITE_CODE)));
  });

  it('denies list for signed-in users', async () => {
    const prospectDb = testEnv.authenticatedContext(PROSPECT_UID).firestore();
    await assertFails(getDocs(collection(prospectDb, 'invitations')));
  });

  it('allows create only by the organizer', async () => {
    const prospectDb = testEnv.authenticatedContext(PROSPECT_UID).firestore();
    await assertFails(
      setDoc(doc(prospectDb, 'invitations', 'FAKE01'), {
        equbId: EQUB_ID,
        inviteCode: 'FAKE01',
        qrPayload: 'ekubhub://join?code=FAKE01',
      }),
    );

    const orgDb = testEnv.authenticatedContext(ORG_UID).firestore();
    await assertSucceeds(
      setDoc(doc(orgDb, 'invitations', 'ORG002'), {
        equbId: EQUB_ID,
        inviteCode: 'ORG002',
        qrPayload: 'ekubhub://join?code=ORG002',
      }),
    );

    // Atomic batch creation of new Equb + organizer membership + invitation.
    const batch = writeBatch(orgDb);
    const newEqubRef = doc(orgDb, 'equbs', 'equb-new');
    batch.set(newEqubRef, {
      title: 'Batch Equb',
      description: 'Created atomically',
      contributionAmount: 500,
      frequency: 'monthly',
      memberLimit: 4,
      organizerId: ORG_UID,
      memberUids: [ORG_UID],
      createdAt: Timestamp.fromDate(new Date('2026-12-30T00:00:00Z')),
    });
    batch.set(doc(newEqubRef, 'memberships', ORG_UID), {
      equbId: 'equb-new',
      userId: ORG_UID,
      role: 'organizer',
      status: 'active',
      joinedAt: Timestamp.fromDate(new Date('2026-12-30T00:00:00Z')),
    });
    batch.set(doc(orgDb, 'invitations', 'NEW001'), {
      equbId: 'equb-new',
      inviteCode: 'NEW001',
      qrPayload: 'ekubhub://join?code=NEW001',
    });
    await assertSucceeds(batch.commit());
  });
});

describe('/equbs/{equbId}/memberships/{uid} pending join requests', () => {
  it('allows pending member creation with a valid matching invite code', async () => {
    const prospectDb = testEnv.authenticatedContext(PROSPECT_UID).firestore();
    const ref = doc(prospectDb, 'equbs', EQUB_ID, 'memberships', PROSPECT_UID);
    await assertSucceeds(
      setDoc(ref, {
        equbId: EQUB_ID,
        userId: PROSPECT_UID,
        displayName: 'Prospect',
        role: 'member',
        status: 'pending',
        inviteCode: INVITE_CODE,
        joinedAt: null,
      }),
    );
    assert.ok((await getDoc(ref)).exists());
  });

  it('denies creation with missing, nonexistent, or mismatched invite code', async () => {
    const prospectDb = testEnv.authenticatedContext(PROSPECT_UID).firestore();
    const ref = doc(prospectDb, 'equbs', EQUB_ID, 'memberships', PROSPECT_UID);

    await assertFails(
      setDoc(ref, {
        equbId: EQUB_ID,
        userId: PROSPECT_UID,
        role: 'member',
        status: 'pending',
        joinedAt: null,
      }),
    );

    await assertFails(
      setDoc(ref, {
        equbId: EQUB_ID,
        userId: PROSPECT_UID,
        role: 'member',
        status: 'pending',
        inviteCode: 'NOPE99',
        joinedAt: null,
      }),
    );
  });

  it('denies self-assigning active status or organizer role', async () => {
    const prospectDb = testEnv.authenticatedContext(PROSPECT_UID).firestore();
    const ref = doc(prospectDb, 'equbs', EQUB_ID, 'memberships', PROSPECT_UID);

    await assertFails(
      setDoc(ref, {
        equbId: EQUB_ID,
        userId: PROSPECT_UID,
        role: 'member',
        status: 'active',
        inviteCode: INVITE_CODE,
        joinedAt: null,
      }),
    );

    await assertFails(
      setDoc(ref, {
        equbId: EQUB_ID,
        userId: PROSPECT_UID,
        role: 'organizer',
        status: 'pending',
        inviteCode: INVITE_CODE,
        joinedAt: null,
      }),
    );
  });
});
