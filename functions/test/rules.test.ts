import { readFileSync } from 'node:fs';
import { join } from 'node:path';
import { after, before, describe, it } from 'node:test';
import {
  assertFails, initializeTestEnvironment, type RulesTestEnvironment,
} from '@firebase/rules-unit-testing';
import { doc, getDoc, setDoc } from 'firebase/firestore';

// Runs only under the Firestore emulator (npm run test:emulator).
const host = process.env.FIRESTORE_EMULATOR_HOST;

describe('firestore.rules', { skip: !host && 'needs the Firestore emulator' }, () => {
  let env: RulesTestEnvironment;
  before(async () => {
    const [h, port] = (host ?? 'localhost:8080').split(':');
    env = await initializeTestEnvironment({
      projectId: 'demo-dreamloom',
      firestore: {
        host: h,
        port: Number(port),
        rules: readFileSync(join(__dirname, '../../../firestore.rules'), 'utf8'),
      },
    });
  });
  after(async () => {
    await env?.cleanup();
  });

  it('a signed-in player cannot write anything directly', async () => {
    const db = env.authenticatedContext('bob').firestore();
    await assertFails(setDoc(doc(db, 'players/bob'), { claimed: 50 }));
    await assertFails(setDoc(doc(db, 'codes/DREAM-FAKE'), { owner: 'bob' }));
    await assertFails(setDoc(doc(db, 'referrals/bob'), { inviter: 'x', status: 'qualified' }));
  });

  it('nor read other players\' data, or their own', async () => {
    const db = env.authenticatedContext('bob').firestore();
    await assertFails(getDoc(doc(db, 'players/alice')));
    await assertFails(getDoc(doc(db, 'players/bob')));
  });

  it('signed-out clients get nothing either', async () => {
    const db = env.unauthenticatedContext().firestore();
    await assertFails(getDoc(doc(db, 'codes/DREAM-7K2Q')));
    await assertFails(setDoc(doc(db, 'codes/DREAM-7K2Q'), { owner: 'eve' }));
  });
});
