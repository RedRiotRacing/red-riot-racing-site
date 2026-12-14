# Red Riot Racing V6.33 — Leadership position visibility

New **Leadership — Show or hide positions** editor in Pages CMS. Each of the 13 standard leadership roles has an independent boolean switch. Set a role to false to remove its card from the public Leadership page; toggle true to restore the same position and existing data. All roles default to visible. The underlying leadership records are never deleted. An optional `visible` flag is also recognized for additional nonstandard roles. Empty sections are hidden where appropriate.

The safe-swap installer preserves existing JSON files, initializes the new visibility JSON only if absent, and appends the new CMS collection to the repository's existing `.pages.yml` instead of overwriting it. No videos are included.
