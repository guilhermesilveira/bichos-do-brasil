import { env } from 'cloudflare:workers';
import type { ChatGPTUser } from '@/app/chatgpt-auth';
import {
  commonAndUncommonPets,
  petById,
  rarePets,
  starterPet,
  type PetCard,
  type PetRarity,
} from '@/app/pet-catalog';

type BoosterRow = {
  id: string;
  booster_date: string;
  opened_at: number;
  chosen_pet_id: string | null;
  chosen_at: number | null;
};

type BoosterCardRow = {
  slot: number;
  pet_id: string;
  rarity: Exclude<PetRarity, 'starter'>;
};

export type BoosterCardView = PetCard & { slot: number };

export type BoosterView = {
  id: string;
  date: string;
  openedAt: number;
  chosenPetId: string | null;
  chosenAt: number | null;
  cards: BoosterCardView[];
};

export type CollectionSnapshot = {
  today: string;
  booster: BoosterView | null;
  history: BoosterView[];
  ownedPetIds: string[];
};

export function saoPauloDateKey(date = new Date()): string {
  const parts = new Intl.DateTimeFormat('en-US', {
    timeZone: 'America/Sao_Paulo',
    year: 'numeric',
    month: '2-digit',
    day: '2-digit',
  }).formatToParts(date);
  const part = (type: Intl.DateTimeFormatPartTypes) => parts.find((item) => item.type === type)?.value ?? '';
  return `${part('year')}-${part('month')}-${part('day')}`;
}

export async function touchCollectionUser(user: ChatGPTUser): Promise<void> {
  const now = Date.now();
  await env.DB.prepare(
    `INSERT INTO collection_users (user_id, email, first_seen_at, last_seen_at)
     VALUES (?, ?, ?, ?)
     ON CONFLICT(user_id) DO UPDATE SET email = excluded.email, last_seen_at = excluded.last_seen_at`,
  ).bind(user.id, user.email, now, now).run();
}

export async function userCanDownloadPet(userId: string, petId: string): Promise<boolean> {
  if (petId === starterPet.id) return true;
  const row = await env.DB.prepare(
    'SELECT 1 AS allowed FROM user_pets WHERE user_id = ? AND pet_id = ? LIMIT 1',
  ).bind(userId, petId).first<{ allowed: number }>();
  return Boolean(row?.allowed);
}

export async function getCollectionSnapshot(user: ChatGPTUser): Promise<CollectionSnapshot> {
  await touchCollectionUser(user);
  const today = saoPauloDateKey();
  const [booster, history, ownedRows] = await Promise.all([
    readBoosterForDate(user.id, today),
    readBoosterHistory(user.id),
    env.DB.prepare(
      'SELECT pet_id FROM user_pets WHERE user_id = ? ORDER BY acquired_at, pet_id',
    ).bind(user.id).all<{ pet_id: string }>(),
  ]);

  const ownedPetIds = [starterPet.id, ...ownedRows.results.map((row) => row.pet_id)];
  return { today, booster, history, ownedPetIds: [...new Set(ownedPetIds)] };
}

export async function openDailyBooster(user: ChatGPTUser): Promise<BoosterView> {
  await touchCollectionUser(user);
  const today = saoPauloDateKey();
  const existing = await readBoosterForDate(user.id, today);
  if (existing) return existing;

  const firstTwo = pickDistinct(commonAndUncommonPets, 2);
  const rare = pickDistinct(rarePets, 1)[0];
  const offered = [...firstTwo, rare];
  const boosterId = `${user.id}:${today}`;
  const openedAt = Date.now();

  await env.DB.batch([
    env.DB.prepare(
      `INSERT OR IGNORE INTO daily_boosters
       (id, user_id, booster_date, opened_at, chosen_pet_id, chosen_at)
       VALUES (?, ?, ?, ?, NULL, NULL)`,
    ).bind(boosterId, user.id, today, openedAt),
    ...offered.map((pet, slot) => env.DB.prepare(
      `INSERT OR IGNORE INTO booster_cards (booster_id, slot, pet_id, rarity)
       VALUES (?, ?, ?, ?)`,
    ).bind(boosterId, slot, pet.id, pet.rarity)),
  ]);

  const created = await readBoosterForDate(user.id, today);
  if (!created) throw new Error('Não foi possível abrir o booster de hoje.');
  return created;
}

export async function chooseBoosterCard(
  user: ChatGPTUser,
  boosterId: string,
  petId: string,
): Promise<{ booster: BoosterView; alreadyOwned: boolean }> {
  await touchCollectionUser(user);
  const today = saoPauloDateKey();
  const booster = await env.DB.prepare(
    `SELECT id, booster_date, opened_at, chosen_pet_id, chosen_at
     FROM daily_boosters WHERE id = ? AND user_id = ? AND booster_date = ? LIMIT 1`,
  ).bind(boosterId, user.id, today).first<BoosterRow>();
  if (!booster) throw new CollectionChoiceError('Booster não encontrado.', 404);

  if (booster.chosen_pet_id) {
    if (booster.chosen_pet_id !== petId) {
      throw new CollectionChoiceError('Você já escolheu outra carta deste booster.', 409);
    }
    const current = await readBoosterById(user.id, boosterId);
    if (!current) throw new CollectionChoiceError('Booster não encontrado.', 404);
    return { booster: current, alreadyOwned: true };
  }

  const offered = await env.DB.prepare(
    'SELECT 1 AS offered FROM booster_cards WHERE booster_id = ? AND pet_id = ? LIMIT 1',
  ).bind(boosterId, petId).first<{ offered: number }>();
  if (!offered?.offered || !petById[petId] || petId === starterPet.id) {
    throw new CollectionChoiceError('Essa carta não pertence ao booster.', 400);
  }

  const alreadyOwned = await userCanDownloadPet(user.id, petId);
  const chosenAt = Date.now();
  const update = await env.DB.prepare(
    `UPDATE daily_boosters SET chosen_pet_id = ?, chosen_at = ?
     WHERE id = ? AND user_id = ? AND chosen_pet_id IS NULL`,
  ).bind(petId, chosenAt, boosterId, user.id).run();

  if ((update.meta.changes ?? 0) !== 1) {
    throw new CollectionChoiceError('Este booster acabou de receber outra escolha.', 409);
  }

  await env.DB.prepare(
    `INSERT OR IGNORE INTO user_pets (user_id, pet_id, acquired_at, source_booster_id)
     VALUES (?, ?, ?, ?)`,
  ).bind(user.id, petId, chosenAt, boosterId).run();

  const updated = await readBoosterById(user.id, boosterId);
  if (!updated) throw new CollectionChoiceError('Booster não encontrado.', 404);
  return { booster: updated, alreadyOwned };
}

export class CollectionChoiceError extends Error {
  constructor(message: string, readonly status: number) {
    super(message);
  }
}

async function readBoosterForDate(userId: string, date: string): Promise<BoosterView | null> {
  const row = await env.DB.prepare(
    `SELECT id, booster_date, opened_at, chosen_pet_id, chosen_at
     FROM daily_boosters WHERE user_id = ? AND booster_date = ? LIMIT 1`,
  ).bind(userId, date).first<BoosterRow>();
  return row ? hydrateBooster(row) : null;
}

async function readBoosterById(userId: string, boosterId: string): Promise<BoosterView | null> {
  const row = await env.DB.prepare(
    `SELECT id, booster_date, opened_at, chosen_pet_id, chosen_at
     FROM daily_boosters WHERE user_id = ? AND id = ? LIMIT 1`,
  ).bind(userId, boosterId).first<BoosterRow>();
  return row ? hydrateBooster(row) : null;
}

async function readBoosterHistory(userId: string): Promise<BoosterView[]> {
  const rows = await env.DB.prepare(
    `SELECT id, booster_date, opened_at, chosen_pet_id, chosen_at
     FROM daily_boosters WHERE user_id = ? ORDER BY booster_date DESC LIMIT 30`,
  ).bind(userId).all<BoosterRow>();
  return Promise.all(rows.results.map(hydrateBooster));
}

async function hydrateBooster(row: BoosterRow): Promise<BoosterView> {
  const cards = await env.DB.prepare(
    'SELECT slot, pet_id, rarity FROM booster_cards WHERE booster_id = ? ORDER BY slot',
  ).bind(row.id).all<BoosterCardRow>();

  return {
    id: row.id,
    date: row.booster_date,
    openedAt: row.opened_at,
    chosenPetId: row.chosen_pet_id,
    chosenAt: row.chosen_at,
    cards: cards.results.flatMap((card) => {
      const pet = petById[card.pet_id];
      return pet ? [{ ...pet, rarity: card.rarity, slot: card.slot }] : [];
    }),
  };
}

function pickDistinct<T>(pool: T[], count: number): T[] {
  const remaining = [...pool];
  const result: T[] = [];
  while (result.length < count && remaining.length > 0) {
    const index = randomIndex(remaining.length);
    result.push(remaining.splice(index, 1)[0]);
  }
  return result;
}

function randomIndex(maximum: number): number {
  const value = new Uint32Array(1);
  crypto.getRandomValues(value);
  return value[0] % maximum;
}
