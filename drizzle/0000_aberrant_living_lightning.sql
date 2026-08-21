CREATE TABLE `download_events` (
	`id` integer PRIMARY KEY AUTOINCREMENT NOT NULL,
	`user_id` text NOT NULL,
	`user_email` text NOT NULL,
	`item_id` text NOT NULL,
	`item_type` text NOT NULL,
	`filename` text NOT NULL,
	`downloaded_at` integer NOT NULL
);
--> statement-breakpoint
CREATE INDEX `download_events_user_id_idx` ON `download_events` (`user_id`);--> statement-breakpoint
CREATE INDEX `download_events_item_id_idx` ON `download_events` (`item_id`);--> statement-breakpoint
CREATE INDEX `download_events_downloaded_at_idx` ON `download_events` (`downloaded_at`);
