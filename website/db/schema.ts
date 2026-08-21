import { index, integer, primaryKey, sqliteTable, text, uniqueIndex } from 'drizzle-orm/sqlite-core';

export const downloadEvents = sqliteTable(
  'download_events',
  {
    id: integer('id').primaryKey({ autoIncrement: true }),
    userId: text('user_id').notNull(),
    userEmail: text('user_email').notNull(),
    itemId: text('item_id').notNull(),
    itemType: text('item_type', { enum: ['app', 'pet'] }).notNull(),
    filename: text('filename').notNull(),
    downloadedAt: integer('downloaded_at', { mode: 'timestamp_ms' }).notNull(),
  },
  (table) => [
    index('download_events_user_id_idx').on(table.userId),
    index('download_events_item_id_idx').on(table.itemId),
    index('download_events_downloaded_at_idx').on(table.downloadedAt),
  ],
);

export const collectionUsers = sqliteTable('collection_users', {
  userId: text('user_id').primaryKey(),
  email: text('email').notNull(),
  firstSeenAt: integer('first_seen_at', { mode: 'timestamp_ms' }).notNull(),
  lastSeenAt: integer('last_seen_at', { mode: 'timestamp_ms' }).notNull(),
});

export const dailyBoosters = sqliteTable(
  'daily_boosters',
  {
    id: text('id').primaryKey(),
    userId: text('user_id').notNull(),
    boosterDate: text('booster_date').notNull(),
    openedAt: integer('opened_at', { mode: 'timestamp_ms' }).notNull(),
    chosenPetId: text('chosen_pet_id'),
    chosenAt: integer('chosen_at', { mode: 'timestamp_ms' }),
  },
  (table) => [uniqueIndex('daily_boosters_user_date_idx').on(table.userId, table.boosterDate)],
);

export const boosterCards = sqliteTable(
  'booster_cards',
  {
    boosterId: text('booster_id').notNull(),
    slot: integer('slot').notNull(),
    petId: text('pet_id').notNull(),
    rarity: text('rarity', { enum: ['common', 'uncommon', 'rare'] }).notNull(),
  },
  (table) => [primaryKey({ columns: [table.boosterId, table.slot] })],
);

export const userPets = sqliteTable(
  'user_pets',
  {
    userId: text('user_id').notNull(),
    petId: text('pet_id').notNull(),
    acquiredAt: integer('acquired_at', { mode: 'timestamp_ms' }).notNull(),
    sourceBoosterId: text('source_booster_id'),
  },
  (table) => [primaryKey({ columns: [table.userId, table.petId] })],
);

export const petActivationTokens = sqliteTable(
  'pet_activation_tokens',
  {
    tokenHash: text('token_hash').primaryKey(),
    userId: text('user_id').notNull(),
    userEmail: text('user_email').notNull(),
    petId: text('pet_id').notNull(),
    createdAt: integer('created_at', { mode: 'timestamp_ms' }).notNull(),
    expiresAt: integer('expires_at', { mode: 'timestamp_ms' }).notNull(),
    usedAt: integer('used_at', { mode: 'timestamp_ms' }),
  },
  (table) => [index('pet_activation_tokens_user_created_idx').on(table.userId, table.createdAt)],
);
