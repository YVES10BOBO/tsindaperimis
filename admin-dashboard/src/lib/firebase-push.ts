// Server only: sends a push message with Firebase Cloud Messaging (HTTP v1).
// The service account is a secret. It is read from a git-ignored file or from
// an environment variable, and never reaches the browser.
import { createSign } from 'node:crypto';
import { readFile } from 'node:fs/promises';
import path from 'node:path';

/** The topic every phone with message notifications turned on has joined. */
const TOPIC = 'all';
const SCOPE = 'https://www.googleapis.com/auth/firebase.messaging';

type ServiceAccount = { project_id: string; client_email: string; private_key: string };

export class PushSetupError extends Error {}

async function serviceAccount(): Promise<ServiceAccount> {
  let text = process.env.FIREBASE_SERVICE_ACCOUNT;
  if (!text) {
    try {
      text = await readFile(path.join(process.cwd(), 'firebase-service-account.json'), 'utf8');
    } catch {
      throw new PushSetupError('Urufunguzo rwa Firebase ntirubonetse. Shyira dosiye firebase-service-account.json muri folder admin-dashboard.');
    }
  }
  let account: Partial<ServiceAccount>;
  try {
    account = JSON.parse(text);
  } catch {
    throw new PushSetupError('Dosiye ya Firebase service account si JSON yemewe.');
  }
  if (!account.project_id || !account.client_email || !account.private_key) {
    throw new PushSetupError('Iyi si dosiye ya Firebase service account (si google-services.json). Yikure muri Project settings → Service accounts.');
  }
  return account as ServiceAccount;
}

const encode = (value: object) => Buffer.from(JSON.stringify(value)).toString('base64url');

/** Exchanges a signed statement for a short-lived access token. */
async function accessToken(account: ServiceAccount): Promise<string> {
  const now = Math.floor(Date.now() / 1000);
  const unsigned = `${encode({ alg: 'RS256', typ: 'JWT' })}.${encode({
    iss: account.client_email,
    scope: SCOPE,
    aud: 'https://oauth2.googleapis.com/token',
    iat: now,
    exp: now + 600,
  })}`;
  const signature = createSign('RSA-SHA256').update(unsigned).sign(account.private_key, 'base64url');
  const response = await fetch('https://oauth2.googleapis.com/token', {
    method: 'POST',
    headers: { 'Content-Type': 'application/x-www-form-urlencoded' },
    body: new URLSearchParams({ grant_type: 'urn:ietf:params:oauth:grant-type:jwt-bearer', assertion: `${unsigned}.${signature}` }),
    signal: AbortSignal.timeout(15000),
  });
  const data = await response.json().catch(() => ({}));
  if (!response.ok || !data.access_token) {
    throw new Error(`Firebase yanze urufunguzo (${data.error_description ?? response.status}).`);
  }
  return data.access_token;
}

export async function sendPushToAll(title: string, body: string): Promise<void> {
  const account = await serviceAccount();
  const token = await accessToken(account);
  const response = await fetch(`https://fcm.googleapis.com/v1/projects/${encodeURIComponent(account.project_id)}/messages:send`, {
    method: 'POST',
    headers: { Authorization: `Bearer ${token}`, 'Content-Type': 'application/json' },
    body: JSON.stringify({
      message: {
        topic: TOPIC,
        notification: { title, body },
        android: { priority: 'HIGH' },
      },
    }),
    signal: AbortSignal.timeout(15000),
  });
  if (!response.ok) {
    const data = await response.json().catch(() => ({}));
    throw new Error(`Firebase ntiyohereje ubutumwa (${data.error?.message ?? response.status}).`);
  }
}
