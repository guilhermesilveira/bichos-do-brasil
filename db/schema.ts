import { integer, sqliteTable, text } from 'drizzle-orm/sqlite-core';

export const downloadEvents = sqliteTable('download_events', {
  id: integer('id').primaryKey({ autoIncrement: true }),
  userId: text('user_id').notNull(),
  userEmail: text('user_email').notNull(),
  itemId: text('item_id').notNull(),
  itemType: text('item_type', { enum: ['app', 'pet'] }).notNull(),
  filename: text('filename').notNull(),
  downloadedAt: integer('downloaded_at', { mode: 'timestamp_ms' }).notNull(),
});
