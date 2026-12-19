# Message rendering (Components V2)

The single seam every Discord message goes through, and the subject-first trick
that keeps push notifications readable.

`Bot::Discord::Components` (`app/bot/discord/`) holds the shared Components V2 primitives —
the `CONTAINER`/`TEXT_DISPLAY`/`SEPARATOR` type ids, the `COMPONENTS_V2` flag, and the
`container`/`text`/`separator` builders — so every sender (role messages, `/info`, the
owner broadcast, the onboarding DM, activity-log entries) renders the same way and the
brand colour lives in one place (`Bot::Config::ACCENT_COLOR`, the container default).
External links on a command response go in link buttons under the message, not inline
markdown: `container(blocks, buttons: [Components.link_button(url:, label:), …])` appends
an action row as a sibling after the container (see `/info` and `/donate`).
`Components.send_to(channel, rendered, allowed_mentions:, subject:)` owns the positional
`channel.send_message` shape (nil content + components + flags), so call sites never
enumerate the discordrb signature. Senders that hold only a channel ID go over raw REST
through `Components.create_with_subject(channel_id:, subject:, rendered:,
allowed_mentions:, reply_to_id:, fallback:)`: reminders and feed posts (the jobs process
has no gateway) and the LFG ping replies (which need `reply_to_id`).
Components V2 messages carry no `content`, so their push notifications have an empty
preview — proactive sends (reminders, the owner broadcast, the onboarding DM) therefore
pass a `subject:`: the wrapper sends it as plain content (the notification fires on
create with that preview), then `convert_to_v2` edits the message into the container
(explicit null content + the `COMPONENTS_V2` flag — Discord only allows this conversion
plain→V2, never back). A failed conversion is logged and leaves the readable plain
message standing, or edits it to `fallback:` when one is given (feed posts pass the subject
plus the link). The conversion drops the subject from the channel, so a card that should
keep it repeats the subject as its first text block (feed posts do). `create_with_subject` raises only when the create fails, never once the
message exists, so a caller can release a claim on a raise without risking a second ping.

Every raw-REST create goes through `Components.create_message`, which retries through
`Bot::Discord::IdempotentCreate`. Discord's edge can answer a 5xx or time out after the
message was already created, and discordrb then raises whatever its JSON parse of the
HTML error page throws. The create sends one random `nonce` with `enforce_nonce: true` on
every attempt, so Discord returns the existing message instead of posting a duplicate.
A 5xx or a transport error anywhere in the error's cause chain is retried, up to three
attempts with a short pause; a 4xx raises at once. Attachments are rewound before each
attempt, because the multipart upload reads them to the end. The welcome join and leave
messages use it too, so a gateway-side sender with a plain message calls
`create_message` rather than `bot.send_message`.

A job that posts to Discord includes `PostsToDiscord`: `ReportsExhaustion`'s retry, plus
`discard_on` for `UnknownChannel` and `NoPermission`, which a retry cannot fix. discordrb
raises `NoPermission` for every 403, closed DMs included. A job that needs more on those
errors (deleting a reminder, a feed failure notice) declares its own `discard_on` with a
block after the include, because ActiveJob checks the last handler first. Work that runs
after the message exists reports its failure through `Rails.error.report` instead of
raising, because a retry would post the message again. A job that
sends one message passes `nonce: discord_nonce`, a nonce derived from the job id. The
retried job then sends the same nonce, and Discord drops the duplicate for the first few
minutes of retries. A nonce must not repeat across messages, so a job that sends several
needs one per message. `Feeds::PostJob` and `TwilightStruggle::PostJob` create inside an
operation and still send a random nonce on each run.

## Mentioning a user

A Discord client resolves `<@id>` against a lazily-filled local member store, and the
user objects in a message payload's `mentions` array are one of the two things that
fill it. `allowed_mentions` decides that array, so a mention posted under
`{parse: []}` renders as `@unknown-user` for every viewer whose client never met the
user — permanently, for a member who was banned before that client ever saw them. A
message that names a user therefore does two things: it allows that user in
`allowed_mentions`, and it prints the name next to the mention
(`Moderation::UserLabel.for` renders `mention (username)`) so the entry still reads
after a rename or a deleted account. Whether the allowed mention also fires a real
ping is the caller's decision to make and to defend: the moderation log allows the
offender because a private log channel delivers no notification to them, while
`Welcomes::JoinAnnouncement` allows the joiner and sets `SUPPRESS_NOTIFICATIONS`
(`1 << 12`) instead, so the mention resolves without a sound. `send_to(silent: true)`
sets the same flag; the image-scan log uses it for every flag of a message after the
first, so twenty flagged images in one message ping staff once.

The subject-first flow makes this two API calls, and **a mention allowed on both of
them can ping twice**. `send_to` therefore splits the allow-list: the plain create
gets the caller's `allowed_mentions` verbatim, and `convert_to_v2` receives only its
`users:` entries. Roles are dropped there because a ping-bearing subject already
mentioned the staff or game role in its own text. User mentions survive into the edit
because they live in the container body, which the create never contained, so the
edit is the first call that can put them in the `mentions` array. When adding a
mention to any message, work out which of the two calls carries it and allow it on
that call alone. Senders that skip the subject (an activity-log entry with no staff
ping, a role message) take the plain `send_message` branch, where the allow-list
applies once, and the callers of `create_with_subject` (LFG ping replies, reminders, feed
posts) and the one direct `convert_to_v2` caller (the LFG join refresh) ping from their
own create and keep the suppressed default on the edit.

`Components.edit` is the raising edit (feed card refreshes catch what they need); `convert_to_v2` is the swallowing one, logging a failed conversion and returning `false`.
