CREATE TABLE `download_events` (
	`id` integer PRIMARY KEY AUTOINCREMENT NOT NULL,
	`user_id` text NOT NULL,
	`user_email` text NOT NULL,
	`item_id` text NOT NULL,
	`item_type` text NOT NULL,
	`filename` text NOT NULL,
	`downloaded_at` integer NOT NULL
);
