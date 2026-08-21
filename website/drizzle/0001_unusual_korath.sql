CREATE TABLE `booster_cards` (
	`booster_id` text NOT NULL,
	`slot` integer NOT NULL,
	`pet_id` text NOT NULL,
	`rarity` text NOT NULL,
	PRIMARY KEY(`booster_id`, `slot`)
);
--> statement-breakpoint
CREATE TABLE `collection_users` (
	`user_id` text PRIMARY KEY NOT NULL,
	`email` text NOT NULL,
	`first_seen_at` integer NOT NULL,
	`last_seen_at` integer NOT NULL
);
--> statement-breakpoint
CREATE TABLE `daily_boosters` (
	`id` text PRIMARY KEY NOT NULL,
	`user_id` text NOT NULL,
	`booster_date` text NOT NULL,
	`opened_at` integer NOT NULL,
	`chosen_pet_id` text,
	`chosen_at` integer
);
--> statement-breakpoint
CREATE UNIQUE INDEX `daily_boosters_user_date_idx` ON `daily_boosters` (`user_id`,`booster_date`);--> statement-breakpoint
CREATE TABLE `user_pets` (
	`user_id` text NOT NULL,
	`pet_id` text NOT NULL,
	`acquired_at` integer NOT NULL,
	`source_booster_id` text,
	PRIMARY KEY(`user_id`, `pet_id`)
);
