import { env } from 'cloudflare:workers';
import type { ChatGPTUser } from '@/app/chatgpt-auth';
import { getDownloadItem, type DownloadItem } from '@/app/download-catalog';
import { userCanDownloadPet } from '@/app/collection-store';

const siteOrigin = 'https://bichos-do-brasil.guilherme-silveira.chatgpt.site';
const tokenLifetimeMs = 5 * 60 * 1000;
const auditRetentionMs = 7 * 24 * 60 * 60 * 1000;
const maximumIssuesPerMinute = 20;

type ActivationTokenRow = {
  token_hash: string;
  user_id: string;
  user_email: string;
  pet_id: string;
  expires_at: number;
  used_at: number | null;
};

export type ConsumedPetActivation = ActivationTokenRow & {
  object: R2ObjectBody;
  item: DownloadItem;
};

export async function issuePetActivation(user: ChatGPTUser, petId: string) {
  const item = getDownloadItem(petId);
  if (!item || item.kind !== 'pet' || !(await userCanDownloadPet(user.id, petId))) {
    throw new PetActivationError('Este bichinho ainda não faz parte da sua coleção.', 403);
  }

  const now = Date.now();
  const recent = await env.DB.prepare(
    'SELECT COUNT(*) AS total FROM pet_activation_tokens WHERE user_id = ? AND created_at >= ?',
  ).bind(user.id, now - 60_000).first<{ total: number }>();
  if ((recent?.total ?? 0) >= maximumIssuesPerMinute) {
    throw new PetActivationError('Muitas tentativas seguidas. Aguarde um minuto e tente novamente.', 429);
  }

  const token = randomToken();
  const tokenHash = await sha256(token);
  const expiresAt = now + tokenLifetimeMs;

  await env.DB.batch([
    env.DB.prepare(
      'DELETE FROM pet_activation_tokens WHERE expires_at < ?',
    ).bind(now - auditRetentionMs),
    env.DB.prepare(
      `INSERT INTO pet_activation_tokens
       (token_hash, user_id, user_email, pet_id, created_at, expires_at, used_at)
       VALUES (?, ?, ?, ?, ?, ?, NULL)`,
    ).bind(tokenHash, user.id, user.email, petId, now, expiresAt),
  ]);

  const downloadURL = `${siteOrigin}/api/activate/${encodeURIComponent(token)}`;
  const launchURL = new URL('bichosdobrasil://ativar');
  launchURL.searchParams.set('url', downloadURL);

  return {
    launchUrl: launchURL.toString(),
    fallbackDownloadUrl: `/download/${encodeURIComponent(petId)}`,
    expiresAt,
  };
}

export async function consumePetActivation(token: string): Promise<ConsumedPetActivation> {
  if (!/^[A-Za-z0-9_-]{43}$/.test(token)) {
    throw new PetActivationError('Este passe de ativação expirou ou já foi usado.', 410);
  }

  const tokenHash = await sha256(token);
  const row = await env.DB.prepare(
    `SELECT token_hash, user_id, user_email, pet_id, expires_at, used_at
     FROM pet_activation_tokens WHERE token_hash = ? LIMIT 1`,
  ).bind(tokenHash).first<ActivationTokenRow>();
  const now = Date.now();

  if (!row || row.used_at !== null || row.expires_at < now) {
    throw new PetActivationError('Este passe de ativação expirou ou já foi usado.', 410);
  }

  const item = getDownloadItem(row.pet_id);
  if (!item || item.kind !== 'pet') {
    throw new PetActivationError('Bichinho indisponível.', 404);
  }

  const object = await env.DOWNLOADS.get(item.storageKey);
  if (!object) {
    throw new PetActivationError('Arquivo temporariamente indisponível.', 503);
  }
  if (object.size > 64 * 1024 * 1024) {
    throw new PetActivationError('O arquivo do bichinho ultrapassa o limite permitido.', 503);
  }

  const update = await env.DB.prepare(
    `UPDATE pet_activation_tokens SET used_at = ?
     WHERE token_hash = ? AND used_at IS NULL AND expires_at >= ?`,
  ).bind(now, tokenHash, now).run();
  if ((update.meta.changes ?? 0) !== 1) {
    throw new PetActivationError('Este passe de ativação já foi usado.', 410);
  }

  await env.DB.prepare(
    `INSERT INTO download_events
      (user_id, user_email, item_id, item_type, filename, downloaded_at)
     VALUES (?, ?, ?, 'pet', ?, ?)`,
  ).bind(row.user_id, row.user_email, item.id, item.filename, now).run();

  return { ...row, used_at: now, object, item };
}

export class PetActivationError extends Error {
  constructor(message: string, readonly status: number) {
    super(message);
  }
}

function randomToken(): string {
  const bytes = crypto.getRandomValues(new Uint8Array(32));
  const binary = Array.from(bytes, (byte) => String.fromCharCode(byte)).join('');
  return btoa(binary).replaceAll('+', '-').replaceAll('/', '_').replace(/=+$/, '');
}

async function sha256(value: string): Promise<string> {
  const digest = await crypto.subtle.digest('SHA-256', new TextEncoder().encode(value));
  return Array.from(new Uint8Array(digest), (byte) => byte.toString(16).padStart(2, '0')).join('');
}
