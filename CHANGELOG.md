# Changelog

All notable user-facing changes to shrkbot are documented here. Internal
refactors, tooling, and CI changes are omitted; see the git history for those.

This project follows [Semantic Versioning](https://semver.org).

## [3.16.0] - 2026-12-18

### Added
- Servers can follow a whole Twitch category from the new "Categories" tab on the Twitch page. ([#465](https://github.com/badBlackShark/shrkbot/pull/465), [#466](https://github.com/badBlackShark/shrkbot/pull/466), [#468](https://github.com/badBlackShark/shrkbot/pull/468))
- Category follows can be limited to streams with a minimum viewer count or in chosen languages, and can ignore channels. ([#466](https://github.com/badBlackShark/shrkbot/pull/466), [#468](https://github.com/badBlackShark/shrkbot/pull/468))
- A category follow shows how many live streams match its filters right now. ([#469](https://github.com/badBlackShark/shrkbot/pull/469))
- A stream that a channel follow already posts is not posted again by a category follow. ([#466](https://github.com/badBlackShark/shrkbot/pull/466))
- When a stream switches between two followed categories that post in the same channel, its live card carries over. ([#467](https://github.com/badBlackShark/shrkbot/pull/467))
- A notice appears on the website when a Steam or Twitch follow can no longer post in its channel. ([#456](https://github.com/badBlackShark/shrkbot/pull/456))
- A collapsed post type shows its channel and role overrides. ([#446](https://github.com/badBlackShark/shrkbot/pull/446))
- The Steam post preview shows placeholders for the game artwork and the first image. ([#447](https://github.com/badBlackShark/shrkbot/pull/447))

### Changed
- In Twitch category search, the closest name matches come first. ([#482](https://github.com/badBlackShark/shrkbot/pull/482))
- Message template fields use the regular font instead of monospace. ([#432](https://github.com/badBlackShark/shrkbot/pull/432))
- The reset button on push notification text only shows once the text differs from the default. ([#434](https://github.com/badBlackShark/shrkbot/pull/434))
- Segmented controls and number steppers have names for screen readers, and arrow keys move between options. ([#445](https://github.com/badBlackShark/shrkbot/pull/445))
- The Twilight Struggle tournament toggle says "Subscribed" or "Not subscribed". ([#448](https://github.com/badBlackShark/shrkbot/pull/448))
- Plugin cards, server cards, and dashboard rows line up across each row, and the footer is shorter. ([#489](https://github.com/badBlackShark/shrkbot/pull/489))
- Diagnostic reports store only the host of an outgoing request, never the full address. ([#442](https://github.com/badBlackShark/shrkbot/pull/442))

### Fixed
- A failed save no longer resets the form and loses unsaved changes. ([#437](https://github.com/badBlackShark/shrkbot/pull/437))
- Looking for Game asks for a role on every card instead of silently dropping an empty one. ([#427](https://github.com/badBlackShark/shrkbot/pull/427))
- Twitch go-live posts are no longer delayed when Twitch briefly fails to answer. ([#455](https://github.com/badBlackShark/shrkbot/pull/455))
- Dropdown search results no longer drop the space between highlighted words. ([#482](https://github.com/badBlackShark/shrkbot/pull/482))
- Dismissing a toast no longer makes the toasts above it jump. ([#440](https://github.com/badBlackShark/shrkbot/pull/440))
- The Twilight Struggle tournament preview shows the inherited name display instead of "Name only". ([#448](https://github.com/badBlackShark/shrkbot/pull/448))
- Enabling and disabling plugins from two tabs at once can no longer leave a plugin enabled without the plugin it needs. ([#429](https://github.com/badBlackShark/shrkbot/pull/429))

## [3.15.1] - 2026-11-18

### Fixed
- Revoked Discord logins and signed-out server previews no longer send repeated requests to Discord. ([#420](https://github.com/badBlackShark/shrkbot/pull/420))
- Fixed an issue that could bypass Twilight Struggle API authentication. ([#419](https://github.com/badBlackShark/shrkbot/pull/419))

## [3.15.0] - 2026-11-18

### Added
- Preview frames and thumbnails can now be turned off for Twitch posts. ([#408](https://github.com/badBlackShark/shrkbot/pull/408))
- The preview for Twitch posts now shows placeholders for preview images. ([#408](https://github.com/badBlackShark/shrkbot/pull/408))
- Errors will now be tracked with Sentry. Requires `SENTRY_DSN` to be set. ([#406](https://github.com/badBlackShark/shrkbot/pull/406))

### Changed
- Pages with no other settings than an enable/disable toggle now save instantly. This includes Steam, Twitch, and Twilight Struggle. ([#409](https://github.com/badBlackShark/shrkbot/pull/409))
- Animations have been improved and unified across the board. Reduced motion is respected. ([#400](https://github.com/badBlackShark/shrkbot/pull/400), [#401](https://github.com/badBlackShark/shrkbot/pull/401), [#402](https://github.com/badBlackShark/shrkbot/pull/402), [#403](https://github.com/badBlackShark/shrkbot/pull/403))

### Fixed
- The preview for Twitch posts now shows the viewer count again. ([#407](https://github.com/badBlackShark/shrkbot/pull/407))

## [3.14.0] - 2026-11-16

### Added
- Servers can follow Twitch channels. Twitch is a Beta plugin in the Integrations group. Add a channel by its name, `@name`, or `twitch.tv` link, then pick the post types to follow: Live, Highlights, Uploads, Featured clips, and Clips. A server can follow up to 25 Twitch channels. ([#335](https://github.com/badBlackShark/shrkbot/pull/335), [#344](https://github.com/badBlackShark/shrkbot/pull/344), [#353](https://github.com/badBlackShark/shrkbot/pull/353), [#358](https://github.com/badBlackShark/shrkbot/pull/358))
- When a followed channel goes live, shrkbot posts a Live card with the title, the category, the profile picture, and a "Watch on Twitch" button. The card shows the stream preview, or the category's box art while Twitch has no preview yet. Twitch reports a go-live to shrkbot within seconds, and a check every 10 minutes catches any it missed. ([#339](https://github.com/badBlackShark/shrkbot/pull/339), [#340](https://github.com/badBlackShark/shrkbot/pull/340), [#346](https://github.com/badBlackShark/shrkbot/pull/346))
- The Live card updates while the stream runs. A title or category change edits it within seconds. Every 10 minutes the card gets a new preview frame and the viewer count, which can be turned off per follow. ([#347](https://github.com/badBlackShark/shrkbot/pull/347))
- When the stream ends, the Live card becomes "Summary with VOD link" (the default), "Summary", "Leave as is", or "Delete the post". The summary says how long the stream ran in its category. If the title changed, it lists each title with its duration instead, up to 15 lines. ([#348](https://github.com/badBlackShark/shrkbot/pull/348))
- Highlights, uploads, featured clips, and clips are checked every 10 minutes. Only featured clips from the last 48 hours are posted. A clip that is both new and featured posts once, as a featured clip. ([#353](https://github.com/badBlackShark/shrkbot/pull/353))
- A Twitch follow can be limited to up to 100 categories. The filter applies to Live and Clips, because highlights and uploads have no category. A stream that switches into a chosen category posts and pings at the switch. When it switches out, the card shows the switch, or is deleted until the stream switches back. ([#354](https://github.com/badBlackShark/shrkbot/pull/354), [#355](https://github.com/badBlackShark/shrkbot/pull/355), [#359](https://github.com/badBlackShark/shrkbot/pull/359))
- A Twitch follow pings one role, and each post type can override it with another role or "No ping". ([#353](https://github.com/badBlackShark/shrkbot/pull/353), [#393](https://github.com/badBlackShark/shrkbot/pull/393))
- Each post type of a Steam game or a Twitch channel can post to its own channel. Without one, it posts to the follow's channel. The list of followed channels shows a post type's own channel when it differs, as in `All clips · #clips · @Clips`. ([#363](https://github.com/badBlackShark/shrkbot/pull/363))
- Each post type has its own push notification text, separate from the message above the card. Existing custom messages were copied into it, so existing push notifications read the same. ([#357](https://github.com/badBlackShark/shrkbot/pull/357))
- Plugins show a New badge for 30 days after they ship, and a Beta badge while they are in testing. Twitch carries both. The Beta badge's tooltip says how to report bugs to the bot owner. ([#341](https://github.com/badBlackShark/shrkbot/pull/341))
- The bot owner gets a DM when Twitch rejects shrkbot's app credentials, when Twitch rate-limits shrkbot, and when the live check has failed for 24 hours. ([#340](https://github.com/badBlackShark/shrkbot/pull/340), [#345](https://github.com/badBlackShark/shrkbot/pull/345), [#350](https://github.com/badBlackShark/shrkbot/pull/350))
- The home page shows a grid of the 8 public plugins, each linking to its preview. It replaces the scrolling list. ([#393](https://github.com/badBlackShark/shrkbot/pull/393))

### Changed
- Server Shield and Integrations are groups now, without a switch of their own. Each protection or service turns on from its own page, which lists every missing setting with a link. The dashboard shows how many plugins of each group are enabled. The update turns off each protection or service whose group was off. ([#393](https://github.com/badBlackShark/shrkbot/pull/393))
- A disabled plugin's settings stay editable. A save while the plugin is off shows a warning that it is still disabled. The settings it still needs are listed above the form, each with a link. ([#393](https://github.com/badBlackShark/shrkbot/pull/393))
- Warnings on the settings pages appear as soon as the form changes, before saving. This covers a public log channel, a staff role without Manage Messages, and a Steam language list without English. ([#393](https://github.com/badBlackShark/shrkbot/pull/393))
- Each post type on the Steam and Twitch follow forms is one card with its channel, message, and push notification text. A click on the card's header opens or folds it. Steam's `{title}` placeholder now fills in the message above the card too. ([#360](https://github.com/badBlackShark/shrkbot/pull/360), [#393](https://github.com/badBlackShark/shrkbot/pull/393))
- New follows start with every post type off, and a follow needs at least one post type to save. ([#360](https://github.com/badBlackShark/shrkbot/pull/360))
- Number fields show a reset button while the value differs from the default. The Looking for Game cooldown and post lifetime, and the Twilight Struggle posting delay, take a unit and accept decimals above the smallest unit. ([#393](https://github.com/badBlackShark/shrkbot/pull/393))
- An empty Twilight Struggle template posts nothing for that kind of result. Before, an empty box used the parent tournament's template. The box starts with the inherited text, and its reset button inherits again. ([#393](https://github.com/badBlackShark/shrkbot/pull/393))
- The Twilight Struggle page leads with the tournament's name. The tournament switcher shows only on a server with more than one tournament. ([#394](https://github.com/badBlackShark/shrkbot/pull/394))
- New servers get join and leave messages as text that can be edited, in place of empty boxes. Existing servers keep their messages. ([#393](https://github.com/badBlackShark/shrkbot/pull/393))
- The website copy is shorter on every settings page. Discord alerts say "The member was banned." in place of "User was banned.", and an alert-only action says that nothing was deleted. ([#393](https://github.com/badBlackShark/shrkbot/pull/393))
- The cookie notice, the Enabled and Disabled badges on the dashboard, and the sidebar's back button are removed. The breadcrumb leads back to the dashboard. ([#393](https://github.com/badBlackShark/shrkbot/pull/393))
- Small text and text on coloured buttons reach a contrast ratio of at least 4.5:1 in both themes. ([#379](https://github.com/badBlackShark/shrkbot/pull/379))
- The privacy policy covers Twitch: clip creator names, the text a server writes for a followed channel, and 14-day retention of received events. Twitch sees your IP address when a page shows a channel's profile picture. The policy also says that shrkbot sets one cookie, the session cookie. ([#358](https://github.com/badBlackShark/shrkbot/pull/358), [#366](https://github.com/badBlackShark/shrkbot/pull/366), [#393](https://github.com/badBlackShark/shrkbot/pull/393))
- Self-hosted instances need `TWITCH_CLIENT_ID` and `TWITCH_CLIENT_SECRET` for Twitch. Without them, the Twitch plugin does nothing. Live updates within seconds also need `TWITCH_EVENTSUB_SECRET` and an `https` `WEB_BASE_URL`. Without those, live status comes from the 10-minute check. ([#336](https://github.com/badBlackShark/shrkbot/pull/336), [#340](https://github.com/badBlackShark/shrkbot/pull/340))

### Fixed
- Scam Image Detection scans every image in a message. It checked only the first 4 images of each kind, so 4 harmless images could hide a scam image. Forwarded messages are scanned now, and "Report as scam" and "Toggle global scam block" find their images. ([#395](https://github.com/badBlackShark/shrkbot/pull/395))
- A message with several flagged images is removed, and its author punished, once. Only its first log entry pings staff, unless a later image gets removed. A member who posts many images delays only their own scans. ([#395](https://github.com/badBlackShark/shrkbot/pull/395))
- Logging can no longer be turned off while Server Shield needs it. A save is refused only when it breaks an enabled plugin, so a plugin that already lacked a setting no longer blocks other saves. ([#393](https://github.com/badBlackShark/shrkbot/pull/393))
- A Twilight Struggle result or a short reminder could be lost when its job ran before its data was saved. ([#371](https://github.com/badBlackShark/shrkbot/pull/371))
- A Steam post that moves to another post type now reaches servers that follow only that type. ([#351](https://github.com/badBlackShark/shrkbot/pull/351))
- The server list no longer shows an error page when the connection to Discord resets. ([#341](https://github.com/badBlackShark/shrkbot/pull/341))
- Rails 8.1.4.1 fixes 21 security advisories, and Puma 8.1.1 fixes 7. Puma 8.1 answers 400 to an HTTP/1.1 request without a `Host` header, and rejects paths with an unescaped `{`, `}`, `` ` ``, or `\`. ([#349](https://github.com/badBlackShark/shrkbot/pull/349), [#396](https://github.com/badBlackShark/shrkbot/pull/396))

## [3.13.0] - 2026-10-28

### Added
- Servers can follow Steam games and get their news in a channel. Steam is the first service in the new Integrations plugin group. Add a game by its Steam link or app ID. Then choose the channel, an optional role to ping, and the post types to follow. The post types are patch notes, announcements, and articles, which are the press coverage Steam lists for the game. A server follows up to 25 games. shrkbot checks Steam once an hour, so a post arrives up to an hour after Steam publishes it. ([#310](https://github.com/badBlackShark/shrkbot/pull/310), [#311](https://github.com/badBlackShark/shrkbot/pull/311), [#315](https://github.com/badBlackShark/shrkbot/pull/315), [#317](https://github.com/badBlackShark/shrkbot/pull/317), [#320](https://github.com/badBlackShark/shrkbot/pull/320), [#330](https://github.com/badBlackShark/shrkbot/pull/330))
- A server gets only Steam posts published after it followed that post type, so following a game never replays its backlog. Turning the plugin off and on again does not post what was published in between. A story that appears in two Steam feeds posts once, and the developer's own post wins over press coverage. ([#311](https://github.com/badBlackShark/shrkbot/pull/311))
- Each Steam post is a card that names the game and the post type, then shows the title, the text, and a link. "Preview" shows about 500 characters, and "Full post" up to about 3,500. The game's art is shown beside the title, padded to a square so Discord does not crop it. Each post type can carry its own message above the card, with `{game}`, `{author}`, and `{feed}` placeholders and a live preview. The follow page shows how many of the game's last 20 posts were of each type. ([#318](https://github.com/badBlackShark/shrkbot/pull/318), [#319](https://github.com/badBlackShark/shrkbot/pull/319), [#323](https://github.com/badBlackShark/shrkbot/pull/323))
- Each followed Steam game can be limited to a list of languages. If the language cannot be determined, the post goes through. An empty list posts every language. ([#327](https://github.com/badBlackShark/shrkbot/pull/327))
- When Discord is down, a Steam post retries for about 2.5 hours. If it still fails, the bot owner gets a DM. The owner also gets a DM as soon as Steam rate-limits shrkbot. ([#311](https://github.com/badBlackShark/shrkbot/pull/311), [#330](https://github.com/badBlackShark/shrkbot/pull/330))

### Changed
- Destructive actions on the website open a styled confirmation dialog in place of the browser's confirm box. This covers deleting your account, revoking a bespoke plugin, and the Stop following button on a Steam game. Escape or a click outside the dialog cancels. ([#316](https://github.com/badBlackShark/shrkbot/pull/316))
- The privacy policy lists only personal data and the free text admins write, such as welcome messages and message templates. Plain server settings such as channels, roles, and toggles are no longer listed. It also says that Steam sees your IP address when a page shows a game's art. The terms of service carry Valve's trademark notice. ([#317](https://github.com/badBlackShark/shrkbot/pull/317), [#319](https://github.com/badBlackShark/shrkbot/pull/319), [#328](https://github.com/badBlackShark/shrkbot/pull/328))
- shrkbot needs libvips to boot. The shipped Dockerfiles install it, so a self-hosted instance using them needs no action. A custom deploy installs `libvips42t64` or its distribution's equivalent. ([#323](https://github.com/badBlackShark/shrkbot/pull/323))

### Fixed
- Server Shield no longer crashes on a message whose author has left the server. After a kick or a ban for spam, the rest of the burst crashed before cleanup, so those messages stayed in the channel. A departed author now counts as having no roles, and the burst is cleared. ([#325](https://github.com/badBlackShark/shrkbot/pull/325))

## [3.12.0] - 2026-10-22

### Added
- `/editreminder` changes the text of one of your pending reminders. Pick the reminder from the autocomplete list and give the new message. The due time and where the reminder is delivered stay the same. ([#303](https://github.com/badBlackShark/shrkbot/pull/303))
- Twilight Struggle results can show a player's Discord tag in place of their real name. The "Player names" setting gains "Tag only" beside "Name only" and "Name and tag". With it, a posted result does not tie a player's Discord account to their real name in public. A player who is not on the server, or whose Discord ID twilight-struggle.com did not send, is shown by name instead. Tags never notify anyone. ([#292](https://github.com/badBlackShark/shrkbot/pull/292), [#304](https://github.com/badBlackShark/shrkbot/pull/304))
- Twilight Struggle results can wait up to 7 days before they post, so a result cannot spoil a stream that runs behind. The delay is set in minutes per tournament, and a tournament without its own delay uses its parent tournament's. The delay counts from when the result was reported. An edit during the delay keeps the original posting time, and the post shows the edited result. A result that is already posted is edited immediately. Lowering the delay does not release results that are already waiting. ([#301](https://github.com/badBlackShark/shrkbot/pull/301))

### Changed
- The Twilight Struggle results API requires a time zone in `reported_at`. A value such as `2026-10-22T14:00:00` answers 422, and `2026-10-22T14:00:00Z` is accepted. ([#301](https://github.com/badBlackShark/shrkbot/pull/301))
- shrkbot's logs are deleted after at most 7 days. They previously kept every Twilight Struggle result payload with no time limit. The privacy policy now lists the player and organiser data the logs hold. A self-hosted instance using the shipped deploy configuration logs to journald and needs `MaxRetentionSec=5day` and `MaxFileSec=1day` in `/etc/systemd/journald.conf` for the same limit. ([#300](https://github.com/badBlackShark/shrkbot/pull/300))

### Fixed
- The missing-game warning from 3.11.0 no longer reports a game that was deleted on twilight-struggle.com. It also stays quiet when an old game, edited on the site for the first time, arrives with a low id. shrkbot now remembers the highest game id the site has sent and checks only the ids skipped above it. The first result after updating sets that mark, so a game lost before it arrives is not reported. ([#291](https://github.com/badBlackShark/shrkbot/pull/291))
- With "Name and tag", a player who is not on the server is shown by name instead of as `@unknown-user`. Edits check the server's members again. ([#304](https://github.com/badBlackShark/shrkbot/pull/304))

## [3.11.0] - 2026-09-15

### Added
- shrkbot warns its owner when a reported Twilight Struggle game never arrives. Site game ids ascend without gaps, so a gap in the stored ids is a game that went missing. The check runs a minute after a game arrives, which leaves a game sent at the same moment time to close its own gap, and the bot owner gets a DM naming what is still missing. Each gap is reported once. ([#288](https://github.com/badBlackShark/shrkbot/pull/288))

### Changed
- The Twilight Struggle results API rejects an `external_id` that is not a number. `PUT /api/twilight-struggle/v1/games/abc` answers 422, and tournaments follow the same rule. ([#289](https://github.com/badBlackShark/shrkbot/pull/289))

## [3.10.0] - 2026-09-14

### Added
- The welcome and Twilight Struggle message previews render Discord markdown. Bold, italics, underline, strikethrough, spoilers, headings, subtext, quotes, lists, inline code and code blocks appear as Discord shows them rather than as raw syntax. Checking a template's formatting no longer means sending a real message. User, role and channel mentions, custom emoji and timestamp tags stay as written, because those names only exist on Discord's side. Code blocks carry no syntax highlighting, and a link whose address is not http or https renders as plain text. ([#285](https://github.com/badBlackShark/shrkbot/pull/285))

## [3.9.0] - 2026-09-13

### Added
- Real flags for the seven regions Unicode has no flag emoji for. Catalonia, the Basque Country, Brittany, Galicia, Friesland, Kurdistan and Quebec render their own flags, uploaded to shrkbot's Discord application as custom emoji. Unicode has flag sequences for England, Scotland and Wales and for no other region. So these seven previously rendered a plain black flag or a stand-in: Catalonia showed Andorra's flag, and the Basque Country showed Saint Pierre and Miquelon's. The shipped deploy configuration uploads them when the jobs process boots, so a self-hosted instance using it needs no action. A custom deploy sets `RUN_COUNTRY_FLAG_UPLOAD=1` on the process that posts results, or runs `rails twilight_struggle:upload_country_flags` once. The upload is idempotent, and a later boot only lists what is already there. A boot that cannot reach Discord logs the failure and carries on, and those seven render no flag until an upload succeeds. ([#280](https://github.com/badBlackShark/shrkbot/pull/280))

### Changed
- The Twilight Struggle results API takes a player's `country_code` in place of `flag`. Send the country the way your own data spells it, such as `US` or `SCOT`, and shrkbot picks the flag. Case does not matter, and a code shrkbot does not know renders no flag rather than rejecting the game. A request that still sends `flag` is accepted, the field is ignored, and that player renders without a flag. Every `{usa_flag}` style token renders as before, so no template needs a change. ([#280](https://github.com/badBlackShark/shrkbot/pull/280))

## [3.8.2] - 2026-08-20

### Fixed
- A Twilight Struggle tournament sent with the status `Closed` is treated as closed. The check compared against the exact lowercase text `closed`. A site that capitalises its status names left every finished tournament in the active part of the subscription list. It carried no closed badge, and there was no way to tidy it away. The check now ignores capitalisation and surrounding spaces. `Registration Closed` still counts as open, and the API reference says so. ([#275](https://github.com/badBlackShark/shrkbot/pull/275))

## [3.8.1] - 2026-08-19

### Fixed
- The production image does not build in 3.8.0. That release dropped Active Storage, which removed the `storage` directory from the repository, but the Dockerfile still changed that directory's owner, so the build stopped with `chown: cannot access 'storage': No such file or directory`. This affects self-hosting only; the hosted bot is unaffected. ([#273](https://github.com/badBlackShark/shrkbot/pull/273))

## [3.8.0] - 2026-08-19

### Added
- Preview mode. `/preview` and `/preview/<plugin>` render the real plugin config pages against a demo server, with no bot invite and no sign-in required. Every field, dropdown and Discard button works; only saving is off, refused in the UI and again server-side. A banner on each preview page says nothing is saved. There is one entry point per state: the foot of the landing page when signed out, the empty server list, and the "Don't see a server?" card under your server grid. ([#246](https://github.com/badBlackShark/shrkbot/pull/246), [#247](https://github.com/badBlackShark/shrkbot/pull/247), [#249](https://github.com/badBlackShark/shrkbot/pull/249), [#250](https://github.com/badBlackShark/shrkbot/pull/250))
- Welcomes can skip the leave message for a member who was kicked or banned, so a server no longer announces the departure of someone staff removed. Off by default. Discord's member-remove event carries no reason, and it has no ordering guarantee against the audit-log entry that does, so shrkbot notes kicks and bans in a 30-second in-memory ledger and holds the leave message for 3 seconds before checking it. This needs the View Audit Log permission, which the default invite grants. Discord's prune is not covered, because its audit entry is a bulk count with no per-user target. ([#239](https://github.com/badBlackShark/shrkbot/pull/239))
- The Twilight Struggle results API takes an optional `rating_before` and `rating_after` per player on `PUT /games/{external_id}`. Both are validated as numbers between -100000 and 100000; fractional and negative ratings are accepted, because rating systems produce both. Twelve new template tokens render them: `{usa_rating_before}`, `{usa_rating_after}` and `{usa_rating_change}`, plus the same three for `ussr`, `winning` and `losing`. The change token is the difference between the two ratings, rounded to 2 decimals and always signed, such as `+12`. A rating shrkbot did not receive renders empty, as `{winning_method}` does. No shipped template uses the new tokens, so put them in your own template to see them. Ratings are rendered into the Discord message and never stored, exactly like a player's name or flag. ([#240](https://github.com/badBlackShark/shrkbot/pull/240))

### Changed
- Bespoke plugins granted to your server sort into their own section at the top of the dashboard, above a separator line, each carrying the copper puzzle-piece badge the bespoke plugins page already uses. The section and the line appear only when your server has one. Sorting stays alphabetical within each section, and plugins you cannot manage still come last. ([#242](https://github.com/badBlackShark/shrkbot/pull/242))
- Moderation log entries name the offender as a mention followed by their username, instead of a bare mention with all notifications suppressed. Suppressing a mention strips the user from the message payload, so a client that never cached the member rendered `@unknown-user`, which is every client once the member is banned. The offender's mention is now allowed through, so the user object rides along and the mention always resolves. A member who can still see the log channel gets a real ping; after a ban or a kick, nothing is delivered. ([#244](https://github.com/badBlackShark/shrkbot/pull/244))
- The plugin marquee on the landing page can be scrolled by hand. It is a horizontally scrollable region with a hidden scrollbar, the mouse wheel is mapped to it, and touch drag works. The wheel offset wraps at half the track width, where the duplicated card row repeats, so the scroll never reaches an end. Hover still pauses the animation. While the pointer is over the banner, the wheel scrolls the banner rather than the page. Under `prefers-reduced-motion` the scrollbar stays visible, because no animation runs there to show that the row moves. ([#270](https://github.com/badBlackShark/shrkbot/pull/270))
- Every badge variant carries a 1px border in its own hue. Only the copper badge had one, so on a bespoke plugin row a copper badge and a status badge sat side by side and read as different components. The success, warning and danger borders are mixed at 34% of their own colour in the light theme and 22% in the dark one. Badges are 2px larger as a result. ([#243](https://github.com/badBlackShark/shrkbot/pull/243))
- The welcome message placeholders copy on click, the same as the Twilight Struggle template tokens. Click `{user}`, `{username}`, `{displayname}` or `{membercount}` under the message boxes to copy it. Each chip is a real button, so it takes keyboard focus and activation, and the confirmation is announced to screen readers. Copying needs a secure context, so a dashboard self-hosted over plain HTTP reports "Copy failed" rather than going quiet. ([#240](https://github.com/badBlackShark/shrkbot/pull/240))
- The Twilight Struggle template tokens are grouped into five labelled rows by what each one describes: the game, the USA player, the USSR player, the winner and the loser. Reading one row teaches the naming of the other four. Click a token to copy it. ([#240](https://github.com/badBlackShark/shrkbot/pull/240))
- The Twilight Struggle results API no longer requires `winning_method` on a game. A site that does not record how a game ended can leave it out, and `{winning_method}` then renders empty, as `{turn}` already did without a `winning_turn`. Templates keep the punctuation around the token, so `in {turn} ({winning_method})` reads `in Turn 7 ()` for a game sent without one. ([#229](https://github.com/badBlackShark/shrkbot/pull/229))

### Fixed
- Bans logged "was banned by an unknown moderator. No reason was given." even when Discord's audit log held both, and kicks logged nothing at all. shrkbot polled the audit-log endpoint the moment the gateway event arrived, and Discord writes the entry afterwards, so the poll routinely came back empty. Ban, kick and timeout logs now read the audit-log entry Discord pushes, which carries the performer, the reason and the target. This also drops an audit-log request that fired on every member departure, voluntary ones included. It needs the View Audit Log permission, which the default invite grants. Without it, moderation logging stays silent instead of naming an unknown moderator. ([#238](https://github.com/badBlackShark/shrkbot/pull/238))
- Reordering roles or channels no longer makes the bot rewrite every role and channel in the server. Discord fires one event per role or channel whose position changed, so dragging one role to the top of a 60-role server sent 60 events, and each one triggered a full resync of roughly 3600 row writes. Channels were heavier still, because every channel's permission overwrites were rebuilt on each pass. The bursts exhausted the bot's database connections and set off a run of error DMs to the bot owner. Each event now writes only the role or channel it names. ([#233](https://github.com/badBlackShark/shrkbot/pull/233), [#234](https://github.com/badBlackShark/shrkbot/pull/234))
- Revoking a role's access to a channel could leave the old permission overwrite in shrkbot's copy of your server, so its view of who can see a channel drifted from Discord's. Stale overwrites are pruned now. ([#234](https://github.com/badBlackShark/shrkbot/pull/234))
- One burst of errors no longer sends the bot owner minutes of repeat DMs. Repeats of the same error from the same source within 5 minutes are counted rather than sent, and the next report says how many it stands for, so a storm still reads as a storm. The bot process also runs a database pool sized for gateway bursts rather than the web default, which is what the storms were reporting. ([#232](https://github.com/badBlackShark/shrkbot/pull/232))
- Toggling a plugin from the dashboard re-rendered its row with the locked and manageable flags reset to their defaults instead of the row's real state. ([#242](https://github.com/badBlackShark/shrkbot/pull/242))
- Alert and notice toasts are readable in the dark theme. Their background was a 14% tint over transparency, and a toast floats above the page rather than sitting on a card, so the content behind it showed through the message. The same 14% tint is now mixed into the card surface, which keeps the intended appearance and leaves callouts, badges and hover tints on the translucent tokens they need. ([#248](https://github.com/badBlackShark/shrkbot/pull/248))
- A tooltip no longer stays on screen after you click what it belongs to. The bubble revealed on focus, and a mouse click focuses the trigger, so clicking a template token, a welcome placeholder or a reset button left its tooltip up until focus moved elsewhere, where it could sit on top of the next tooltip you hovered. It reveals on keyboard focus only now, and hover still covers the mouse. ([#240](https://github.com/badBlackShark/shrkbot/pull/240))

## [3.7.0] - 2026-07-27

### Added
- A public page at `/bespoke-plugins` describing bespoke plugin work: how a commission goes, the Twilight Struggle plugin as an example, and how to get in touch. shrkbot itself stays free; a bespoke plugin may carry a small fee agreed up front. Linked from the top bar for both signed-out visitors and dashboard users. ([#227](https://github.com/badBlackShark/shrkbot/pull/227))
- Public API documentation at [badblackshark.github.io/shrkbot](https://badblackshark.github.io/shrkbot/), generated from the OpenAPI schema. Covers the base URL, key auth, idempotent upserts and status codes, plus per-field descriptions and response bodies for the Twilight Struggle API, so the machine-readable contract no longer has to be requested by mail. ([#226](https://github.com/badBlackShark/shrkbot/pull/226))

### Fixed
- Signing in with Discord did nothing in Safari and Chromium browsers: the site's Content Security Policy blocked the form submission once it redirected to Discord, with no visible error. Firefox was unaffected, which made it look like a mobile-only problem. ([#225](https://github.com/badBlackShark/shrkbot/pull/225))

## [3.6.0] - 2026-07-27

### Added
- Bespoke plugins: plugins the bot owner activates for one specific server, rather than shipping to everyone. A bespoke plugin stays invisible on every other server (no plugin card, no sidebar entry, no config page, no slash commands), and revoking the grant switches it off. Managed from a new owner-only admin page. ([#215](https://github.com/badBlackShark/shrkbot/pull/215))
- First bespoke plugin: Twilight Struggle, built for twilight-struggle.com and available only to servers the bot owner grants it to. Tournament and game results from the site are posted into a Discord channel of your choice, as plain text matching the site's own announcements. Each tournament gets a channel, three message templates (win, tie, video) with a live preview, a ping control, and an archive toggle; bracket tournaments inherit anything you leave blank from their league. Several servers can subscribe to the same tournament, each with its own channel and wording, and games with a video always use the spoiler-free template. ([#213](https://github.com/badBlackShark/shrkbot/pull/213), [#216](https://github.com/badBlackShark/shrkbot/pull/216), [#217](https://github.com/badBlackShark/shrkbot/pull/217), [#218](https://github.com/badBlackShark/shrkbot/pull/218))
- Tournament organisers listed on twilight-struggle.com can configure that plugin, including subscribing servers to their tournament, without being a Discord admin of those servers. A server admin still has to switch the plugin on once, which is that server's consent. ([#220](https://github.com/badBlackShark/shrkbot/pull/220))
- The results API those tournaments arrive on (`/api/twilight-struggle/v1`) is key-gated and issued by the bot owner, not open for general use. Result payloads (player names, flags, winning side and method) are validated and rendered into the Discord message, never stored. ([#213](https://github.com/badBlackShark/shrkbot/pull/213))

### Changed
- Plugins you can see but not configure now render as locked: a disabled configure button on the plugin card and a non-navigable sidebar entry, instead of an error page after the click. ([#219](https://github.com/badBlackShark/shrkbot/pull/219))

### Fixed
- Welcome messages with "Ping on join" off no longer render the new member as `@unknown-user` for anyone who was offline when they joined. The mention now resolves for everyone, and the joiner still gets no notification sound or push. A template containing `@everyone` is also no longer pingable on that path. ([#212](https://github.com/badBlackShark/shrkbot/pull/212))

## [3.5.2] - 2026-07-24

### Fixed
- Enabling a plugin from its own config page, rather than from the dashboard plugin card, left its slash commands unregistered on Discord until the next bot restart. Turning Looking for Game on from the LFG page enabled it everywhere except Discord's command list, so `/lfg` never showed up. Every plugin config page now registers and unregisters its commands as the enable switch changes. ([#210](https://github.com/badBlackShark/shrkbot/pull/210))

## [3.5.1] - 2026-07-23

### Fixed
- The Looking for Game config page silently discarded every save on the live bot. The `lfg` plugin row was missing from the production database (seeds only ran when the database was first created), so saves returned 404 and the page reloaded with nothing persisted. Plugin seeding now runs on every boot. ([#208](https://github.com/badBlackShark/shrkbot/pull/208))
- The minimum-membership-age fields on the Looking for Game config page showed the browser's default spinner arrows instead of the site's +/- stepper controls. ([#208](https://github.com/badBlackShark/shrkbot/pull/208))

## [3.5.0] - 2026-07-23

### Added
- New plugin: Looking for Game. `/lfg` posts a group-up call that pings a configured role, with a Join button other members press to sign up, an optional start time that re-pings the joiners when it arrives, and a "Done looking" button for the creator. Posts store nothing in shrkbot's database; the state lives in the Discord message itself, and the post is deleted when it expires. ([#201](https://github.com/badBlackShark/shrkbot/pull/201), [#202](https://github.com/badBlackShark/shrkbot/pull/202))
- A Looking for Game config page on the website: which roles can be pinged, which channels allow posts, required and excluded role gates, a minimum-membership age, a cooldown, and how long a post stays up. Each pingable role can add its own role gates and override the channel list and membership age, and denied `/lfg` attempts can be surfaced on the logging page. ([#204](https://github.com/badBlackShark/shrkbot/pull/204))

### Fixed
- Welcome messages no longer render `@unknown-user` on servers with membership screening. The member is still pending when Discord announces the join, so the mention never resolved and stayed broken on the posted message; the welcome is now held until onboarding completes. On those servers the welcome now lands after Discord's own join message instead of before it. ([#206](https://github.com/badBlackShark/shrkbot/pull/206))

## [3.4.0] - 2026-07-18

### Added
- A one-time dismissible cookie notice on the website, clarifying that shrkbot only sets technical cookies and nothing third-party. ([#185](https://github.com/badBlackShark/shrkbot/pull/185))
- The roles config page now shows a callout recommending you raise shrkbot's role when it still sits at the bottom of the role list, where it can't assign any role. ([#192](https://github.com/badBlackShark/shrkbot/pull/192))

### Changed
- `/remind` confirmations now echo the reminder text back, so you can verify the reminder saved what you meant. ([#189](https://github.com/badBlackShark/shrkbot/pull/189))
- External links on `/info` and `/donate` (GitHub, invite, server settings, donation) moved from inline text links to proper link buttons under the message. ([#190](https://github.com/badBlackShark/shrkbot/pull/190))
- The onboarding DM for new servers now includes a direct contact for setup help. ([#191](https://github.com/badBlackShark/shrkbot/pull/191))

### Fixed
- Push notifications for proactive messages (like a reminder arriving in your DMs) no longer show an empty preview; they now carry the message text. ([#187](https://github.com/badBlackShark/shrkbot/pull/187))
- Security: a reminder delivered to a channel can no longer ping other users or roles through mentions in its text; mentions only resolve for the reminder's recipient, and reminder durations are bounded. ([#175](https://github.com/badBlackShark/shrkbot/pull/175))
- Security: web config forms now verify that submitted channels and the staff role actually belong to the server being configured, instead of accepting any snowflake. ([#174](https://github.com/badBlackShark/shrkbot/pull/174), [#183](https://github.com/badBlackShark/shrkbot/pull/183))
- Security: dashboard access is re-verified against Discord before every config write, so an admin demoted or removed on Discord loses access immediately instead of when their cached session expires. ([#176](https://github.com/badBlackShark/shrkbot/pull/176))
- Security hardening from a full audit: an enforcing Content Security Policy on the website, session rotation on sign-in, runtime re-checks of declared command permissions, a byte cap on attachment downloads during image scanning, rate limiting on the live server list, and leave messages that can never ping. ([#177](https://github.com/badBlackShark/shrkbot/pull/177), [#182](https://github.com/badBlackShark/shrkbot/pull/182), [#181](https://github.com/badBlackShark/shrkbot/pull/181), [#179](https://github.com/badBlackShark/shrkbot/pull/179), [#178](https://github.com/badBlackShark/shrkbot/pull/178), [#184](https://github.com/badBlackShark/shrkbot/pull/184))

## [3.3.0] - 2026-07-13

### Added
- Owner-curated global scam-image blocklist. A right-click "Toggle global scam block" command lets the bot owner mark an image's fingerprint as a known scam across every server, without shipping a build. Matches are treated like a normally-detected scam: each server's own dismissal still wins, and the owner's list never applies the harsher confirmed-punishment escalation reserved for a server's own confirmations. ([#160](https://github.com/badBlackShark/shrkbot/pull/160))
- Welcome messages gain a per-server "Ping on join" toggle, so the member mention can still render as a clickable pill without firing a notification. On by default, so existing servers keep pinging. ([#166](https://github.com/badBlackShark/shrkbot/pull/166))
- Open Graph and Twitter card meta tags, so a shared shrkbot link shows a proper title, description, and preview image. ([#164](https://github.com/badBlackShark/shrkbot/pull/164))

### Changed
- Single-selection role menus can now toggle a role off: clicking the role you already hold removes it without replacement, instead of doing nothing, so you can return to holding none of the set. ([#167](https://github.com/badBlackShark/shrkbot/pull/167))
- The manual "Report as scam" and global-scam commands now inspect link-preview embeds and pasted CDN image links, not just attachments, matching the automatic scan. The per-source image cap is also raised from 3 -> 4. ([#163](https://github.com/badBlackShark/shrkbot/pull/163))
- Confirmed scam-image fingerprints are now retained for 180 days instead of 30, so a moderator's confirmation survives a scam campaign going quiet for a month or more. ([#171](https://github.com/badBlackShark/shrkbot/pull/171))
- The "Report as scam" action is now surfaced as an info callout under the consent warning on the Image Scanning page, instead of a small footer note. ([#170](https://github.com/badBlackShark/shrkbot/pull/170))
- Scam-text keyword weights retuned for the current scam wave: added crypto-casino and bonus-offer terms, and lowered "withdraw" so it no longer flags on its own in legitimate messages. ([#171](https://github.com/badBlackShark/shrkbot/pull/171))

### Fixed
- shrkbot no longer double-posts its own kicks, bans, and timeouts to the moderation log. ([#169](https://github.com/badBlackShark/shrkbot/pull/169))
- Toggling image scanning from the Server Shield overview page no longer wipes the confirmed-punishment settings on a config whose image-scanning options were never edited. ([#165](https://github.com/badBlackShark/shrkbot/pull/165))
- The public site header logo now links to the home page. ([#168](https://github.com/badBlackShark/shrkbot/pull/168))

## [3.2.0] - 2026-07-12

### Added
- Server Shield now scans images that arrive via link-preview embeds, closing the "post a bare link" evasion where the scam image was never attached to the message. ([#152](https://github.com/badBlackShark/shrkbot/pull/152))
- Server Shield now scans Discord CDN image links pasted as message text, closing the "paste the link instead of attaching" evasion. ([#153](https://github.com/badBlackShark/shrkbot/pull/153))
- Server Shield now scans the first frame of GIF images, covering both uploaded `.gif` files and `.gif` CDN links. ([#154](https://github.com/badBlackShark/shrkbot/pull/154))
- The moderation "new account" age cutoff is now a per-server setting on the Server Shield page (1 to 365 days), and its default is raised from 7 -> 30 days to better catch throwaway scam accounts. ([#150](https://github.com/badBlackShark/shrkbot/pull/150))
- Moderation flag verdicts are now reversible: after confirming or dismissing a flagged image, an "Undo verdict" button lets staff re-decide. ([#157](https://github.com/badBlackShark/shrkbot/pull/157))
- Removal mod-logs now carry an "Undo punishment" button that reverses a reversible action (clears a timeout or lifts a ban) and sends the affected member a best-effort apology DM. Kicks and deleted messages can't be undone. ([#158](https://github.com/badBlackShark/shrkbot/pull/158))

### Changed
- Landing page refresh: a shared footer with a provenance line, updated hero copy, and a version badge in the header linking to the release notes. ([#149](https://github.com/badBlackShark/shrkbot/pull/149))
- Spam attachments are now fingerprinted by file content, so re-posting an identical file under different names across channels is caught instead of slipping past the per-channel threshold. ([#155](https://github.com/badBlackShark/shrkbot/pull/155))

### Fixed
- The bot no longer responds twice to commands and events while a deploy is in flight. Only one bot process is active at a time; expect a few seconds of unresponsiveness at deploy cutover instead. ([#148](https://github.com/badBlackShark/shrkbot/pull/148))
- The Cross-Channel Spam Guard now shows why a save failed instead of silently rejecting an out-of-range value (for example a window over 60 seconds). ([#151](https://github.com/badBlackShark/shrkbot/pull/151))

## [3.1.0] - 2026-07-11

### Added
- Member timeouts, kicks and bans are logged to the activity log, as toggleable events under a new Moderation group on the logging page. Each entry shows the affected user, the moderator, and the reason (via the guild audit log). ([#126](https://github.com/badBlackShark/shrkbot/pull/126))
- Server Shield can apply a distinct, harsher punishment to images matching a scam confirmed on your own server, overriding the general image-scan punishment. Defaults to reusing the general punishment. ([#135](https://github.com/badBlackShark/shrkbot/pull/135))
- Per-server "Ping staff on alerts" toggle on the Server Shield page. On by default; when off, alerts still post to the log channel without pinging. ([#134](https://github.com/badBlackShark/shrkbot/pull/134))
- The moderation page warns when the configured staff role lacks Manage Messages, which would silently hide staff commands from its members. ([#129](https://github.com/badBlackShark/shrkbot/pull/129))

### Changed
- Command permissions now defer to Discord's native permission system. A Server Settings → Integrations override granting a role access to a command is respected at runtime, instead of being vetoed. ([#128](https://github.com/badBlackShark/shrkbot/pull/128))
- The server switcher now appears on every plugin config page, not just the dashboard. ([#133](https://github.com/badBlackShark/shrkbot/pull/133))

### Fixed
- Guild commands (`/ping`, the "Report as scam" context menu) now register on real servers, filtered by each server's enabled plugins. Previously they only registered on the dev test server, so no guild command existed in production. ([#127](https://github.com/badBlackShark/shrkbot/pull/127))
- Inviting shrkbot from the website now grants its permissions and creates its managed role, deferring to the app's configured install settings. ([#125](https://github.com/badBlackShark/shrkbot/pull/125))
- Config changes saved on the website no longer fail during a Redis outage, and the bot resubscribes to the config bus automatically after Redis drops. ([#131](https://github.com/badBlackShark/shrkbot/pull/131))
- Fixed the vertical alignment of the "within" connector between the spam-guard number steppers. ([#130](https://github.com/badBlackShark/shrkbot/pull/130))

## [3.0.0] - 2026-07-10

Full rewrite from Crystal/discordcr to Ruby 4 / Rails 8.1 / discordrb. The bot
now runs as three processes (web, bot, job worker) on a shared Postgres + Redis
instead of a single monolith.

### Added
- A website alongside the bot. Per-server configuration now lives on the website: log in with Discord, pick your server, and configure everything from there.
- A shared operations layer for all writes, so the bot and the website run the exact same business logic.
- Full test suite with a changed-line coverage gate in CI. The Crystal version had no tests.
- Server Shield, a moderation suite with in-memory message scanning and zero message retention.

### Changed
- Ported plugins: Welcomes, Roles (self-assignment, role sync), and Logging.

### Removed
- All stock market functionality, for now. Not enough users to justify porting it.

## Earlier releases

- [2.0.0](https://github.com/badBlackShark/shrkbot/releases/tag/2.0.0) - 2020-08-19 — Crystal rewrite.
- [v1.3.1](https://github.com/badBlackShark/shrkbot/releases/tag/v1.3.1) - 2018-05-10 — Mutes, reminders, fixes and improvements.
- [1.3.0](https://github.com/badBlackShark/shrkbot/releases/tag/1.3.0) - 2017-11-21 — The original Ruby bot.
