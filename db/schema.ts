import { index, integer, sqliteTable, text } from 'drizzle-orm/sqlite-core';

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
