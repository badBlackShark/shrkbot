# Jobs

Background work runs in Solid Queue (`bin/jobs`). This page covers how a job fails,
retries and reports. For enqueueing from an operation, see
[operations-layer.md](operations-layer.md#enqueueing-jobs).

## Pick a failure policy

A one-off job (a post, a delivery, a report) includes exactly one of these concerns
(`app/jobs/concerns/`):

| Concern | For | On failure |
| --- | --- | --- |
| `PostsToDiscord` | a job that sends, edits or deletes Discord messages | `ReportsExhaustion`, plus `discard_on` for `UnknownChannel` and `NoPermission` |
| `ReportsExhaustion` | any other job whose failure the owner must hear about | 9 attempts with polynomial backoff (about 2.5 hours), then a DM to the owner |
| `NotifiesOwner` | a job whose whole purpose is the owner DM | 10 attempts (about 4 hours), plus the same two discards |

`ReportsExhaustion` enqueues `ReportExhaustedJob` on the last attempt and then re-raises,
so the failed job stays in Solid Queue and can be retried by hand. `NotifiesOwner` retries
longer than `ReportsExhaustion`, so the DM still arrives after the outage that exhausted
the job. A `NotifiesOwner` job never includes `ReportsExhaustion`: it cannot report its
own failure to report.

A Discord job that rescues the permanent errors per call includes `ReportsExhaustion`
only. `Lfg::ExpiryJob` does this, because one deleted message must not stop the others.

Recurring provider jobs (polls, reconciles) include none of them. The next tick is their
retry, and they record failures per watch and alert through `NotifiesOwner` jobs of their
own (see [../integrations/overview.md](../integrations/overview.md)).

## Discards

- A retry cannot fix a deleted channel or a missing permission. discordrb raises
  `NoPermission` for every 403, closed DMs included.
- A job that must do more on those errors declares its own `discard_on` with a block
  **after** the include. ActiveJob checks the last-declared handler first.
  `Reminders::DeliverJob` deletes the reminder there, and `Feeds::PostJob` creates the
  post-failure notification.
- Name discordrb errors as strings (`discard_on "Discordrb::Errors::UnknownMessage"`).
  The class body runs at load time, and the web process enqueues jobs without loading
  discordrb, so a bare constant breaks Puma boot. rspec does not catch it, because
  another spec has already required discordrb.

## Never post twice

A retry reruns the whole `perform`. Once a message exists, a retry must not send it again.

- **Nothing after the send raises into the retry.** Work after a successful send (storing
  the message id, deleting the delivered reminder) rescues its error and reports it
  through `Rails.error.report`. A lost id or a leftover row costs less than a second
  ping. See `Lfg::StartJob#record_ping` and `Reminders::DeliverJob#forget`.
- **One nonce across retries.** `Components.create_message` sends a nonce that Discord
  dedupes for a few minutes (see [../bot/message-rendering.md](../bot/message-rendering.md)).
  It is random per call by default, so a job retry would send a new one. A job that sends
  one message passes `nonce: discord_nonce`, derived from the job id, which survives
  retries. A nonce must never repeat across two messages, so a job that sends several
  messages needs one key per message.
- **A claim before the send.** When a database row says "already posted"
  (`Feeds::Post`), write it before the send and release it only if the send raises.

## A retry can run hours late

A job that retries for 2.5 hours can succeed long after its moment. Check whether the
action still makes sense at the time it runs. `Lfg::StartJob` skips its "starting now"
ping more than 10 minutes after the start (`PING_GRACE`).

## Retention

Job arguments sit in `solid_queue_jobs` until the job is cleared: a finished job a day
after it finishes, a failed one after 30 days (`config/recurring.yml`). A job that carries personal
data needs its own sweep, and the privacy policy states the window. Twilight Struggle
posting is the example: see
[../integrations/twilight-struggle.md](../integrations/twilight-struggle.md). Changing a
concern's attempt count changes that window.

## Renaming or deleting a job class

Queued rows name the class. After a deploy that renames or deletes it, those rows fail
to deserialize. Deploy such a change with an idle queue, and say so in the PR.
