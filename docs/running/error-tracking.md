# Error tracking

shrkbot reports errors, performance traces and one cron check-in to
[Sentry](https://sentry.io). The SDK reads `SENTRY_DSN` from the environment and
sends nothing without it, so a self-hosted copy runs without a Sentry account.

## What each process sends

| Process | Errors | Traces |
|---|---|---|
| web | every unhandled exception in a request | every request |
| jobs | a job's exception once its retries are used up, and a bug an integration job rescues, whenever it also alerts the owner | every job run |
| bot | every exception rescued in a command, an autocomplete, an event handler or the config subscriber | none |

A retried job stays quiet until `retry_on` gives up, the same rule the owner DM
follows: a passing blip is not an issue.

Bot errors go through `Bot::ErrorReporter`. `report` logs the error, hands it
to `Rails.error` and DMs the owner; `track` does the first two only, for
autocomplete, which runs on every keystroke. Sentry subscribes to `Rails.error`
(`config.rails.register_error_subscriber`), so anything else reported there
arrives too, Solid Queue's own thread errors included. In Sentry a bot error
carries the tags `source:bot` and `origin`, for example `origin:command /remind`,
plus `guild_id` when the command or event happened in a server. The owner DM
names the same guild; its throttle stays per error and origin, so one bug firing
in many servers still sends one DM.

The release is the deployed git SHA: the SDK reads `KAMAL_VERSION`, which Kamal
sets in every container.

## Privacy limits

The privacy policy names what a report holds, and the SDK settings behind that
promise are pinned in `spec/config/sentry_spec.rb`, so a dependency bump that
flips a default fails the suite. Three things stay off:

- `send_default_pii` and every `data_collection` category: no user identity,
  cookies, request bodies, query strings, bound query values, job arguments or
  local variables. SQL text goes out as written, so a value put into it through
  a `?` placeholder goes with it.
- The `Referer` request header: it carries the previous page's query string.
- Log forwarding: log lines can quote what a handler was processing.

Outgoing requests leave a breadcrumb (`:http_logger`) and a trace span. Both
pass through `SentryHttpScrubber`, which cuts every URL to `scheme://host`: no
path, query or fragment. A path can hold a Discord interaction token, an
attachment filename or a provider secret, so the rule is an allow-list of the
host rather than a pattern per provider. The breadcrumb keeps only `method`,
`status` and `url`. The span keeps the status and method, and its description
reads `GET https://host`. The host of each outgoing request therefore reaches
Sentry, and the privacy policy says so.

## Cron monitor

The Developer plan has one cron monitor seat. It watches
`integrations_stranded_event_dispatch`, which runs every 5 minutes, so a missed
check-in means the scheduler or the worker is down. Every other task in
`config/recurring.yml` is excluded in `config/initializers/sentry.rb`; with more
seats, delete that line and each task gets its own monitor. The monitor checks in from production only, with a 5-minute margin so a busy queue does not read as a missed run.

## Retention

Sentry sets retention by plan and has no setting to shorten it. The Developer
plan keeps everything for 30 days; a trial or a Team or Business plan keeps
errors for 90. The privacy policy promises "at most 90 days" so it holds on
every plan.

## Local setup

Only production sends. Development and the test suite never do, even with
`SENTRY_DSN` set in `.env`.
