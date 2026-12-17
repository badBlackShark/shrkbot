# Feeds

A server follows a source (today a Steam game) and gets its new posts in a channel.
This page covers the data, polling and posting sides.

The plugin group is "Integrations" (`:integrations`, one sub-plugin per provider such as `:steam`).
`Feeds::` is the capability that posts a source's news into a channel, so its code, tables and this
doc keep the Feeds name; the provider layer is `Integrations::` (see `docs/integrations/`).

## Pages

One catalog group, `:integrations`, gathers the source plugins (`:steam`, `parent: :integrations`).
A new source is another plugin entry, its `Feeds::`
source class (see Sources) and its `resource` in `config/routes.rb` pointing at the
shared Feeds controllers (see Config UI).

- **Integrations** (`Servers::IntegrationsController`): the overview, with no switch. It renders
  `Components::SubPluginDirectory` with one row per sub-plugin
  (`SubPluginStatus.rows(config, parent: :integrations)`), and `Components::SubPluginToggleForms`
  after the page so a row's toggle can submit from the overview. A row toggle posts `enabled`
  to `Servers::PluginsController#update`, which redirects a sub-plugin back to the
  Integrations page.
- **Steam** (`Servers::FeedsController` with `plugin_key: :steam`, rendering the shared
  `Views::Servers::Feeds::Show`, a `Views::Servers::SubPluginShow`):
  lists the games the server follows, with Add, Edit and Stop following (see Config UI).
  `Finders::Feeds::SourceSubscriptions` returns the server's subscriptions on that
  source, ordered by game name, and `Components::Feeds::SubscriptionList` builds the
  channel and role lookups once for all rows. A row shows the game's header image, the
  channel, the pinged role, the followed event types, and a warning when the watch is
  broken (`Integrations::Watch#broken?`).
- Demo data: `config/preview_data.yml` enables Steam and follows two games, each through a
  shared `Integrations::Watch`, see [../web/preview.md](../web/preview.md).

## Sources

A source's `key` names it: `Feeds.source(key)` lookup, copy keys, route helpers
(`server_<key>_subscriptions_path`), DOM ids and the `Components::Feeds::<Key>` modules. Its
`plugin_key` names the plugin it belongs to: activation, catalog entry, sidebar and
`PluginPaths`. One plugin may have several sources (`Feeds.sources_for_plugin`); `key`
defaults to `plugin_key`, so a plugin's first source needs no override. Feeds components and
views that render one source take the source class (`source:`); the plugin-level page and
`SourceTabs` take `plugin_key:`.

A source is a class under `Feeds::` (`Feeds::Steam`) that inherits `Feeds::Source` and
answers `plugin_key`, `key`, `watchers`, `event_types` (in UI order), `template_tokens` (every
token any type fills, blanked when a post has no value), `tokens_for(event_type)` (the
tokens that type can fill, in the placeholder list and the preview) and
`default_notification(event_type)`, plus the settings contract: `settings_association`
(the `Subscription` association that holds its provider settings, which the list finder
preloads), `role_id_for(subscription, event_type)` and `accepts?(subscription, event)`.
`Feeds::Source` gives these a default, and a source overrides only where it differs:
`post_type(event_type)` (the event type itself), `announced_types` (`event_types`),
`max_follows` (`Source::MAX_FOLLOWS`), `postable?(subscription, event)` (true;
the first-post gate, see Twitch categories) and `subscriptions_for(event)` (the source's
subscriptions on the event's watch; `AnnounceJob` asks each source whose
`announced_types` include the event),
`retract?(subscription, event)`
(true when the post is deleted instead of edited; false, Twitch for `StreamEnded` in
`delete` mode and for a switched-away stream in `delete` mode) and
`revive?(subscription, event)` (true when a post shrkbot deleted may be sent again; false,
Twitch for a live event in a chosen category) and
`switched_away?(subscription, event)` (true when a live event no longer fits the follow, so
its card may move to another follow; false, Twitch for a live stream outside the filter). Each source
with settings adds its own `has_one` on `Feeds::Subscription` (`steam_settings`), so the
foreign key and the guild purge follow the subscription. `Subscription#settings` reads
that row and `#build_settings` builds it; the row is built once, with the subscription,
and reading never builds one. Shared code reads settings through the source, except
the Steam config components (list, row, fields, cards), which read the Steam row directly
until they split per source with Twitch.
A source also answers `announcement(event:, subscription:)`: it builds the source's
renderer and does the I/O that renderer needs (Steam: the padded thumbnail via
`Feeds::Steam::Thumbnail`; Twitch: `Feeds::Twitch::LiveImage`).
`Feeds.sources` lists them; a new source adds a class and one entry there. The base holds
defaults only: a method every source answers differently has no stub there, and
`spec/plugins/feeds_spec.rb` enforces the contract.
For the follow form a source also answers `lookup_param` (the lookup page's query param),
`lookup_reference(value)` (turns the submitted lookup value into what the watcher's `resolve`
takes; the base passes it through, `TwitchCategory` reads the id out of a picked
`CategoryValue`), `settings_params` (the permit list for its settings) and `settings_from(permitted)` (the
settings hash that `Subscription#build_settings` and `Ops::Feeds::Subscriptions::Update`
take).

## Twitch categories

`Feeds::TwitchCategory < Feeds::Twitch` follows a Twitch category instead of a channel. It
shares the Twitch plugin, post type (Live only), renderers and `Feeds::Twitch::Ending`,
and overrides `key` (`:twitch_category`), `watchers` (`CategoryWatcher`), `event_types`,
`announced_types` (adds `StreamSampled`, the floor crossing), the settings contract
(`Feeds::TwitchCategory::Settings`, table `feed_twitch_category_settings`) and `accepts?`.
The provider side is in [../integrations/twitch.md](../integrations/twitch.md) § Category
watches: a discovered stream is an event on its own channel watch, so the follow finds
events through `subscriptions_for(event)` (follows on the watch of `event.category_id`),
not through the watch the event sits on.

- **Filters.** `min_viewers`, `languages` (empty means all; a stream of unknown language
  does not match a filter) and `excluded_channels` (normalised to a lowercase login on
  assignment, never looked up). `accepts?` is the category check alone; the filters and
  the dedupe below are in `postable?`, so they decide the first post and a card that is
  already up stays live when a filter changes.
- **Floor.** It gates the first post only: `postable?` is checked in
  `StoryPick#eligible_copy?`, not in `accepts?`, so a stream that dips below the floor
  keeps its card. A stream that climbs past it posts at the crossing: the poll observes a
  stream whose count crosses a floor (`Watch.viewer_floors_for`, from
  `Subscription.viewer_floors`, which asks each source's `viewer_floors`), and the resulting `StreamSampled` is the copy that
  posts. A stream that re-enters below the floor stays retracted until a sample above it.
- **Dedupe.** A category follow does not post a stream that a direct follow of that
  channel in the same server could post: it demands Live and `StoryPick#eligible?` passes
  for it (its own category filter, and followed before the stream started). A direct
  follow for clips only, one whose filter rejects the stream's category, or one added
  mid-stream leaves the category follow posting. Only leaving the category reads as
  `switched_away`.
- **Cap.** Ten category follows per server, counted apart from the 25 channel follows
  (`Source.max_follows`).
- **Revise.** `ReviseJob` finds posts by story key across active subscriptions, because a
  stream that left the category keeps its card.

### Category follows on the website

The Twitch page has two sources, so `Components::Feeds::SourceTabs` renders a
`SegmentedControl` driving the generic `option-panels` controller, one hidden-until-picked
panel per source, each a `SubscriptionList`. A plugin with one source renders its list
directly. `SourceTabs` owns the `<plugin>-config`
container, so the plugin toggle's Turbo Stream replaces both lists, but the replacement
opens the first tab again: the toggle form carries no tab. `?tab=<source key>` picks the
tab, and every redirect and breadcrumb back to the plugin goes through
`Feeds::SubscriptionPaths.plugin_for`, which adds the tab when the plugin has several
sources.

The routes live under `resource :twitch` as `category_subscriptions` at
`/twitch/category-follows`, with `defaults: {source_key: "twitch_category"}`; the helper
names (`new_server_twitch_category_subscription_path`) are what `SubscriptionPaths` builds
from `source.key`. The lookup page takes its input field from
`Components::Feeds::<Source>::LookupField` when one exists
(`TwitchCategory::LookupField`: a single-select `TomSelect` over the same categories
search as the filter), else `Components::Feeds::LookupTextField`. A field whose
`submits_on_pick?` is true sends the lookup when an item is picked, and the page renders no
submit button for it. The category picker does this and submits a `CategoryValue` dump as
`category`; `lookup_reference` reduces it to the id.

The form (`TwitchCategory::SubscriptionFields`) is `DestinationCard` (the follow's one
role), `TwitchCategory::LiveCard` and `TwitchCategory::FiltersCard`. A category follow has
one post type, so `LiveCard` is a plain card with no toggle or disclosure. It opens with the
top-100 limit and, before the follow is saved, the note that streams live at that moment
won't be posted (`subscribed_since`, see Following since), submits Live as a hidden field, and renders `Feeds::EventTypeBody` (shared with `EventTypeSetting`) with
`TwitchCategory::TypeFields`, which has no channel or role override but keeps the viewer and
preview-frame toggles, `Twitch::EndModeField` and `Twitch::SwitchedAwayField`. For the same
reason `SubscriptionRow` shows no post-type badges for a source with one type.
`FiltersCard` holds the floor (a `NumberStepper`), languages (a multiple
`TomSelect` over `Feeds::TwitchCategory::LANGUAGES`, names in
`components.feeds.twitch_category.filters_card.languages`) and excluded channels (a
`TomSelect` with `create` and a space `delimiter`, since Twitch names have no spaces; names
are normalised on assignment, never looked up). Both lists submit a hidden empty entry first
so clearing them reaches the server.
The card opens with `TwitchCategory::StreamCounter` in a callout: how many of the
category's live top-100 streams match the filters on screen right now, out of how many are
live. The `category-counter` controller fetches the
category's top-100 sample once from `Servers::Twitch::Categories::StreamsController`
(`Feeds::TwitchCategory::StreamSample` over `CategoryStreams#current`: the minute poll's
cache, else one Helix call) and recounts in the browser (`lib/category_count`) on every form
`input` or `change`. The sample flags the channels this server already follows directly for
Live in that category, and the count leaves them out, since the dedupe hands them to the
direct follow. A failed fetch is logged and cached for a minute, shows the failure sentence
and is not retried.
`TwitchCategory::PreviewSamples` shows a sample streamer in the previews, since the
watch's name is the category, not a channel, and puts that category in `{category}`. Box art is portrait, so `WatchImage` has a
`twitch_category` shape.

### One card per stream and channel

A server shows one live card per stream and channel. When the follow that holds a card stops
accepting the stream (`switched_away?`) and another active follow of the same server accepts
it, demands Live, posts to the same channel and passes `StoryPick#eligible?` (floor,
language, exclusions and the dedupe included), the card moves: `Ops::Feeds::Posts::HandOff`
edits the message with the new follow's card and ping settings, so nobody is pinged. A card
changes owner only when the stream changes category (category to category, category to
direct follow, direct follow to category). A different channel, a `StreamEnded` and a stream
nobody else accepts keep today's behaviour: the old follow settles its own card, and the new
follow posts with its ping.

- **Rows are markers.** A follow's `feed_posts` row for a story is also its "already announced
  this session" mark, and `AnnounceJob` and `PostJob` skip a follow that has one. A hand-off
  never deletes the old row: it clears `message_id` (`retracted_at` stays nil, so
  `Posts::Revise` never re-posts it) and puts the message on the new follow's row, creating it
  or filling its empty one. A stream that goes A, B, A moves the card back by edit, and A is
  not pinged again. A follow that deleted its card on switching away (`switched_away:
  delete`) gets it back the same way when another follow holds a card in its channel, and
  re-posts it silently only when none does.
- **Who moves it.** `PostJob` for the new follow, through `Ops::Feeds::Posts::Publish`, when
  it has no row yet (`Finders::Feeds::HandedOffPost`); `Posts::Revise` for the old follow
  (`Finders::Feeds::CardSuccessor`, which also covers a follow whose row is empty); and
  `Posts::Revise` for a follow reviving a deleted card (`HandedOffPost` again). Whichever runs
  first moves the card; the others find nothing to do. `CardSuccessor` and `AnnounceJob`
  share `Finders::Feeds::AnnouncedSubscriptions`.
- **Lock.** Both run under `Feeds::StoryLock` (a Postgres advisory transaction lock per
  server and story). It covers the decision between posting and handing off and the Discord
  call itself, so a successor search never sees a claim that is still in flight. `Publish`
  checks for a row again inside the lock and takes a card over only for the story's latest
  event (`Integrations::Event#latest_in_story?`): a late announcement of an older category
  would otherwise move the card away from the follow the stream is back in. `Posts::Revise`
  reloads the post and checks the event is still the latest there, so an event that arrived
  after its first check wins.
- **Checks before the lock.** `StoryPick#eligible?` and `#best?` run before the lock. That is
  safe because they are re-derivable from the event and the follow's settings, and the
  in-lock row check catches a story another job already claimed.
- **A card that is gone.** When Discord no longer has the old card (deleted message, channel
  or permission), `HandOff` forgets the message and returns nothing. `Publish` then posts a
  new card for the follow; `Posts::Revise` ends and the follow waits for the next event.
  When the channel is gone or unwritable, that new post fails the same way and rolls the
  lock's transaction back, forgotten message included; the next revision forgets it again.
- **Paused follows.** A card held by a paused follow can be taken by an active follow, since
  the successor search only looks at active follows.
- **At-least-once.** If the bot crashes after Discord accepts a new message but before the
  transaction commits, the retry posts the story again. The lock spans the send on purpose:
  a hand-off that ran in between would otherwise move a card that has no row yet.

## Config UI

Each source's `resource` (`resource :steam`) routes to `Servers::FeedsController` (show,
update) with `defaults: {plugin_key: "steam"}`, and its `resources :subscriptions` (`new`,
`create`, `edit`, `update`, `destroy`) to `Servers::Feeds::SubscriptionsController` with
`defaults: {source_key: "steam"}`. `FeedsController` (plugin-level) reads
`params[:plugin_key]`, the subscriptions controller reads `params[:source_key]`: a route
default beats a query param of the same name, and `Feeds.source` raises for an unknown key. `FeedsController` overrides
`configuration_url` because `url_for(action: :show)` ignores non-path defaults and picks the
first source's route. `Views::Servers::Feeds::Show` reads `views.servers.<key>.show.*` by
explicit key, since a relative `t` would resolve to `views.servers.feeds.show`. The
subscriptions controller asks the source for `lookup_param`, `settings_params` and
`settings_from`, and checks every `*role_id` key in the settings against the server's roles,
so a new role column needs no extra code. The views are
`Views::Servers::Feeds::Subscriptions::*`, keyed by plugin, and the form renders the
source's own `Components::Feeds::<Source>::SubscriptionFields`, composed from the shared
`DestinationCard` (channel and role to ping) and `EventTypeList` (one `EventTypeSetting`
card per post type) plus the source's cards. The followed list reads
roles through `Feeds::SubscriptionRoles` (`source.role_id_for`): one shared role shows as
"pings @Role", roles that differ by type show on each badge, and a type's channel shows
only when it differs from the follow's. The form posts one hash per post type,
`subscription[choices][<type>]` with `template`, `notification` and `channel_id`; the
controller reads them into `type_choices`, and `SubscribedEvent#apply` normalises them
(blank text and the default notification store nothing) for both `Subscription#follow`
and `Ops::Feeds::Subscriptions::Update`. The follow's channel picker and each type's
are one `Components::Feeds::ChannelField`. Real
servers only: the preview list renders no Add, Edit or Stop following controls, and there
are no preview routes for these pages.

- **Lookup -> form.** `new` without `app` shows the lookup field. With `app`,
  `Feeds::TargetLookup` calls the watcher's `resolve` and returns the target or one error
  (`invalid_reference`, `not_found`, `unavailable`). A game the server already follows
  links to its edit page; otherwise the follow form renders for the resolved target, with
  no post type selected; at least one must be turned on to follow.
  `create` fetches the target again by the hidden `external_id`
  (`TargetLookup.by_external_id`, the watcher's `refresh`) rather than trusting anything
  the form carries. It must not go through `resolve`: that parses user input, and a
  Twitch user id is not a login.
- **Target card.** `Components::Feeds::TargetCard` (picture, name, caption) heads both the
  add page, with a "Not this one?" link, and the edit page, through `TargetBanner`, with a
  link to the game's store page or the channel. The watch's `url` comes from the target on
  follow and on each refresh.
- **Ops.** `Ops::Feeds::Subscriptions::Create` checks the cap, finds or builds the shared
  watch (refreshing its name, `image_url` and `url` from the target), refuses a game the server
  already follows, validates the subscription with its events, then saves the watch and
  the first subscription in one transaction, so the daily orphan prune cannot take a
  fresh watch before its subscription exists. `Update` saves the settings, deletes
  event types that were switched off and adds the new ones; a kept type keeps its
  `subscribed_since` and `template`. `Destroy` removes the subscription and leaves the
  watch for the prune.
- **All post types off is allowed.** It pauses a game without losing its channel, role and
  length; turning a type back on starts from that moment (`subscribed_since`).
- **Paths.** `Feeds::SubscriptionPaths` builds the add, edit and subscription paths from
  the source's plugin key (`new_server_<key>_subscription_path`), so a new source adds a
  nested `resources :subscriptions`, not new path code.
- **Cap.** A server follows at most `source.max_follows` things per source (25 by
  default, `Feeds::Source::MAX_FOLLOWS`; Twitch categories 10): 25 Steam games don't block a Twitch channel. The cap protects each provider's
  request budget, so it counts per source. The list disables Add at the cap and says why
  (`Subscription.cap_message`, one locale key per source under
  `operations.feeds.subscriptions.cap`).
- **Images.** The pages load each game's header image straight from Steam, so the CSP
  `img_src` lists the two Steam image hosts and the privacy policy says Steam sees the
  viewer's IP address. A watch without an `image_url` shows a neutral placeholder.
- **Custom messages.** Each post type is a card (`Components::Feeds::EventTypeSetting`):
  name, help, chevron and toggle in the header; the body holds the channel override
  (`OverrideFields`), the placeholder list once (`MessageFields`, from `tokens_for`), the
  message and the push notification text with live previews (`feed-preview`,
  `lib/feed_template.js`). Turning the type on opens the card, turning it off folds it, and
  a click on the header row does either whether the type is on or off (`disclosure` controller, open state remembered
  in `localStorage`); the border follows the toggle in CSS. `Feeds::Templates.custom` stores `nil` when the text is
  blank, and any text is allowed. Turning a post type off drops its event row, so its
  custom message goes too.
- **Volume line.** Between the top card and the post type cards a lazy Turbo frame (`feed-volume`) loads
  `Servers::Steam::VolumesController#show`, which shows how many of the last 20 news
  items were each post type (`Integrations::Steam::NewsWatcher.volume`,
  `Feeds::VolumeLookup`). The follow and edit pages and saving never call Steam. When Steam
  fails the lookup returns `nil` and the frame stays empty.

- **Twitch pages.** `Feeds::Twitch` answers `channel` as the lookup param and permits
  `role_id` plus the five role columns, `live_end_mode`, `show_viewers`,
  `show_preview_frame`, the four thumbnail columns (`show_highlights_thumbnail`,
  `show_uploads_thumbnail`, `show_featured_clips_thumbnail`, `show_clips_thumbnail`),
  `switched_away` and `categories`.
  `Components::Feeds::Twitch::SubscriptionFields` is the form
  (destination card, post type cards, categories card). `EventTypeList` and
  `EventTypeSetting` take an optional `type_fields:` component class, rendered in each
  card's body with `subscription:`, `event_type:` and `event:` and a block for the text
  fields. `Twitch::TypeFields` puts the role override beside the channel override (it
  passes it into `OverrideFields`), the viewer toggle above Live's text fields and the end
  mode below them. The clip-volume and 48-hour sentences are those types' card help. The
  end mode and the switched-away choice are `Twitch::ModeField` subclasses: a
  `SegmentedControl` over one `Twitch::ModePanel` per mode; the generic `option-panels`
  controller shows the panel matching the control's value (`lib/option_panels.js`).
- **Twitch categories card.** `Twitch::CategoriesCard` (after the post type cards) holds the
  category filter and `Twitch::SwitchedAwayField`, the card's last field. The field only
  matters with a category set, so its wrapper is `hidden` until the select holds a selected
  option (`group-has-[option:checked]/categories:block`, no JS). The filter is a multiple `TomSelect`
  whose `tom_select_search_url_value` points at
  `Servers::Twitch::CategoriesController#index`; the controller's `searchUrl` mode loads
  matches as the user types (`lib/category_options.js`). The endpoint returns
  `Feeds::Twitch::CategorySearch` results as JSON (`503` with `[]` when Twitch fails).
  The search caches per lowercased query for a day through `Feeds::CachedFetch`. Twitch's
  own order puts loose matches first, so the results are re-sorted: the exact name (case,
  spaces and punctuation ignored), then the name without a leading "The"/"A"/"An", then
  names starting with the query, then names with a word starting with it, then the rest,
  each group in Twitch's order. Each
  option's value is `Feeds::Twitch::CategoryValue.dump` (`{"id","name"}` as JSON, id
  first), so saved and searched options match; the controller `parse`s the values and
  drops any it can't read. The search clears its text after each pick
  (`clearAfterSelect`). A hidden empty `subscription[categories][]` goes first, so
  clearing every chip still submits and empties the list. A follow holds at most
  `Settings::MAX_CATEGORIES` (100) categories, enforced by the model and the
  `feed_twitch_settings_categories_max` check constraint. In the switched-away field the
  summary panel previews `PreviewSamples#switched_card`; delete has no preview.
- **Previews per source.** `TemplateField` takes its sample values and card from
  `Feeds::<Source>::PreviewSamples` (`tokens`, `value`, `card`). Twitch's also builds
  the end-mode cards (`end_mode_card`). The labels come from the renderers
  (`EndedAnnouncement::VOD_LABEL`) and the post type's `label` in
  `Feeds::Twitch::POST_TYPES`; the body lines are
  copies of the renderers' text, so a renderer change needs the matching sample change.
  The preview card has no accent bar. Images are blank labelled placeholders at Discord's
  sizes: `thumbnail:` is the 85 px section thumbnail beside the text, `media:` a full-width
  16:9 gallery image after it, and `footer:` the lines after the image. Twitch's image
  and viewer lines follow the type card's `SettingToggle`s through
  `group-has-[[data-setting-toggle=…]:checked]/type`, so `EventTypeSetting`'s card must keep
  `group/type`. The marker values are `viewers` and `image` (each type card holds exactly one image
  toggle, and `group/type` scopes it): Tailwind reads `_` in an arbitrary value as a space,
  so a column name such as `show_viewers` compiles to a selector that never matches. A toggled `media:` class sits on a wrapper, so it never fights the placeholder's
  own `flex`. A role pill comes from the role select in the field's own `data-feed-preview-scope` (the type's card) when it has a
  value, else the top card's role select (`lib/role_scope.js`); a `No ping` override shows
  no pill.
- **Twitch images.** Channel profile pictures load straight from Twitch, so the CSP
  `img_src` lists `static-cdn.jtvnw.net` and the privacy policy says Twitch sees the
  viewer's IP address.

### Twitch

`Feeds::Twitch` is the second source: plugin key `:twitch`, watcher
`Integrations::Twitch::ChannelWatcher`, five event types (`StreamStarted`, the live post,
then `HighlightPublished`, `UploadPublished`, `FeaturedClipPublished` and `ClipCreated`,
in the order the UI lists them). A new follow starts with every type off, and saving
needs at least one. Template
tokens are `streamer`, `category`, `title` and `clipper`; a token a card has no value for
(`clipper` on a live card, `category` on a video) renders empty
(`Feeds::Announcement#template_values`). Its settings live in `feed_twitch_settings`
(`Feeds::Twitch::Settings`, `twitch_settings` on the subscription): a follow-wide
`role_id` plus one override column per post type (`live_role_id`, `highlights_role_id`,
`uploads_role_id`, `featured_clips_role_id`, `clips_role_id`), `show_viewers` (true by
default), `show_preview_frame` (true by default), one `show_<type>_thumbnail` column per video and
clip type (true by default) and `live_end_mode` (see below).
`Settings#show_image?` gates the clip and video thumbnails; `show_preview_frame` gates the
live image (`LiveImage`).
`Settings#role_id_for` is the override or
`role_id`; `#role_override_for` is the column alone (the form's override select). An
override of `Settings::NO_PING` (`0`, never a snowflake) means no ping for that type even
when the follow has a role; the controller skips it on an override column when it
verifies role ids, and still refuses it as the follow's own role.
`Feeds::Twitch::POST_TYPES` holds one `Feeds::Twitch::PostType` per post type, in UI
order: event type, default notification, tokens, role column, image column and eyebrow label.
`event_types`, `template_tokens`, `tokens_for`, `default_notification`,
`Settings#role_id_for`, the follow form's role select and permit list, and every card's
eyebrow read it (`fetch_post_type`). `POSTED_AS` is a different axis: it maps the events
that are not posts onto a post type.
`categories` (jsonb array of `{id, name}`, name kept so the UI needs no API call) limits
a follow to chosen categories; empty means every category. `accepts?` checks the
category id for streams and clips; videos have none and always pass. A stream that
starts outside the filter and switches in posts (and pings) at the switch. Without the
bot's Twitch credentials the Twitch jobs return early, so nothing posts.

`post_type(event_type)` maps an event type to the post type it counts as, and
`announced_types` lists every type that can produce a post. Twitch counts
`StreamUpdated` as a Live post, so a switch into the filter posts. `AnnounceJob`
(who is subscribed), `StoryPick` (since when, which copies compete) and the card's
template and role all go through it. `AnnounceJob` subscribes to every source's
`announced_types`, so the two lists cannot drift.

The Live card shows `<name> · Live on Twitch` as the eyebrow, the stream title as the
heading and `Streaming **<category>**` when the channel has a category, followed by a
stats line, `N watching · started <relative time>` (viewers only with `show_viewers` and
a sampled count, else `Started <relative time>`; Discord renders the relative time live,
so the card needs no edit for uptime), with the
channel's profile picture (`watch.image_url`) as the section thumbnail. The image slot
is empty when `show_preview_frame` is off. Otherwise it holds the stream preview when
Twitch already has a frame, else the category's box art,
else nothing (`Feeds::Twitch::LiveImage`). The preview check is shared per stream for a
minute, so every server following the channel gets the same URL and Discord fetches it once. The accent is Twitch purple and the button
reads "Watch on Twitch". The default notification text is `<name> is live: <title>`.

The video card (`Feeds::Twitch::VideoAnnouncement`, highlights and uploads) shows
`<name> · New highlight on Twitch` or `<name> · New upload on Twitch` as the eyebrow, the
video title as the heading and the length (`About 2 h 36 min`) as the details line, with
the channel's profile picture as the section thumbnail and the video thumbnail as the
image. Videos carry no category and the description is mostly empty or a link, so the card
shows neither. The accent is Twitch purple and the button reads "Watch on Twitch". The
default notification text is `<name> posted a highlight: <title>` or
`<name> uploaded a video: <title>`.

The clip card (`Feeds::Twitch::ClipAnnouncement`, featured and new clips) shows
`<name> · Featured clip on Twitch` or `<name> · New clip on Twitch` as the eyebrow, the
clip title as the heading, `Clipped by <creator> from **<category>**` (without `from` when
the category is unknown) and a stats line, `<seconds> s · made <relative time>`, with the
clip thumbnail as the image. The button reads "Watch the clip". The default notification
text is `New featured clip from <name>: <title>` or `New clip from <name>: <title>`. The
category comes from `Feeds::Twitch::GameLookup`, one cached `/games` call per category for
a day, shared with the Live card's box art; a failed lookup is cached as nil for 10
minutes.

Both cards subclass `Feeds::Twitch::MediaAnnouncement`, which holds what they share
(accent, thumbnail image, link). `Feeds::Twitch::ProfileHeader`, shared with the Live and
ended cards, adds the profile picture and the eyebrow, `<name> · <label>` from the post
type's row; the ended card overrides the eyebrow.

A clip that is both new and featured posts once. `ClipCreated` is secondary, so
`StoryPick` prefers the featured copy. A clip featured after it already posted as new
stays a "New clip" card.

`PostJob` skips an expired event (`Integrations::Event#expired?`, false by default):
a `StreamStarted` or `StreamUpdated` whose session is no longer the watch's open one
(`StreamEvent#expired?`). Only announced types reach `PostJob`, so `StreamSampled` and
`StreamEnded` never ask. The card is
refreshed with title, category, preview or box art and viewers on every `StreamUpdated`
and `StreamSampled`, and edited once more on `StreamEnded` (see Revising a post).

### Switching away

A follow with a category filter can see a stream leave the chosen categories and come
back. `switched_away` (`Feeds::Twitch::Settings`) decides what the live post does while the
stream is outside them, independent of `live_end_mode`:

- `summary` (default): the post is edited into a grey card
  (`Feeds::Twitch::SwitchedAnnouncement`): `<name> · Live on Twitch`, the stream title,
  `Switched to **<category>**` (or `Switched away from the chosen categories` without a
  category) and `Started <relative time>`. No ping line, profile picture kept, the
  "Watch on Twitch" button stays as the stream is still live.
- `delete`: shrkbot deletes the message (`retract?`) and sets the post's `retracted_at`.

Back in a chosen category the live card returns by a normal edit. If shrkbot deleted the
message, `revive?` lets `Posts::Revise` send the card again without a ping and clear
`retracted_at`, but only while `StoryPick` still finds the event eligible: a server that
stopped following Live, or re-enabled the plugin mid-stream, gets no card back. A message a moderator deleted, or one lost to a missing channel or
permission, has no `retracted_at` and stays gone; a re-post that hits a missing channel
or permission clears `retracted_at`, so it is not retried on every sample. When the
stream really ends,
`live_end_mode` applies as usual (`keep` keeps the summary card, stamped with the end,
when the stream ended outside the chosen categories), and a retracted post is not sent again: `revive?` is
false for `StreamEnded`, so the end event does nothing to it.

### How a stream ends

`live_end_mode` decides what happens to the live post when the stream ends
(`Feeds::Twitch::Ending` builds the card):

- `keep`: the live card re-rendered from the story's last live event (ping line and custom
  message kept) plus a last block, `-# Stream ended <relative time>`. Twitch redirects the
  preview to a grey placeholder once the stream is offline, so the ended card reuses the last
  preview URL `LiveImage` saw (`LiveImage.kept_for`, cached two days per stream session),
  falling back to the category box art.
- `delete`: the Discord message is deleted (`retract?`), and the post's `message_id` is cleared
  and `retracted_at` set.
- `mark_ended`: the ended card (`Feeds::Twitch::EndedAnnouncement`): no ping line or custom
  message, grey accent, no image, profile picture kept, no button.
- `mark_ended_with_vod` (default): the ended card with a "Watch the VOD" button when a VOD
  exists, otherwise no button.

The ended card says `<name> · Was live on Twitch`, then either the stream title with
`Streamed **<category>** for about <duration>`, or, with a title history,
`Streamed for about <duration>` and one line per title. A stats line follows:
`At least N viewers at the peak · ended <relative time>` (peak only with `show_viewers`
and a known peak, else `Ended <relative time>`). Every duration reads `about 3 h 12 min`,
rounded to the minute, at least `about 1 min` (`Duration.about`).

Title history (`Feeds::Twitch::TitleHistory`): the go-live title plus every title or
category change, in stream order; a change made after the stream went offline (during the
grace window) is ignored. An entry held for under 5 minutes is dropped, and
consecutive entries with the same title and category merge. It shows only when at least 2
entries remain, at most 15 lines, then `and N more`. A line shows the category only when
the title does not already name it (`Feeds::Twitch::TitleMatch`: the category's words appear
in the title, in order and as whole words, after both are lower-cased, accent-folded,
punctuation turned into spaces, Roman numerals II to XX turned into digits and `&` read as
`and`). There is no typo tolerance: a wrongly hidden category would lose information,
while a redundant one only reads clumsily.

VOD lookup (`Feeds::Twitch::Vod`): one `Videos#for_user` call for the channel's 20 most
recent archives, then the archive of the first session stream id that has one, cached per
session for a day. Only `mark_ended_with_vod` looks. Errors are not rescued: the end edit
is the only chance to add the button, so `RevisePostJob` retries.

## Tables

- `feed_subscriptions` (`Feeds::Subscription`): one row per server and followed watch.
  The `channel_id` to post in. Unique on `[server_configuration_id, watch_id]`.
- `feed_steam_settings` (`Feeds::Steam::Settings`): the Steam-only settings of a
  subscription, 1:1 (unique `subscription_id`). An optional `role_id` to ping,
  `body_length` (`preview` by default, or `full`) and `languages` (empty means every
  language). Check constraints limit `body_length` to its two values and `languages` to
  the model's codes. The row outlives a pause: switching every post type off keeps it.
- `feed_twitch_settings` (`Feeds::Twitch::Settings`): the Twitch-only settings of a
  subscription, 1:1 (unique `subscription_id`). An optional `role_id` and one optional override
  role column per post type,
  `show_viewers`, `show_preview_frame`, the four `show_<type>_thumbnail` columns and `switched_away` (`summary` or `delete`, check-constrained).
- `feed_subscribed_events` (`Feeds::SubscribedEvent`): the event types a subscription
  wants, each with an optional `template` override, an optional `channel_id` and
  `subscribed_since`, the moment that kind of post was followed (see Following since).
  A null `channel_id` means the follow's channel; `Subscription#channel_for(event_type)`
  resolves it (through `post_type`, so a stream update goes where the live post went).
  Unique on `[subscription_id, event_type]`.
- `feed_posts` (`Feeds::Post`): one row per story a subscription posted, holding
  the `story_key`. It is written before the message is sent, so it is the claim that
  keeps a story from posting twice. `channel_id` (the channel the post went to, which can
  differ from the follow's) and `message_id` are set after the send
  (null while it is in flight, and on rows from before they were recorded).
  `retracted_at` is set when shrkbot deletes the message, which tells that deletion apart
  from a lost message. Unique on `[subscription_id, story_key]`.

`watch_id` points at `integration_watches`; see
[../integrations/overview.md](../integrations/overview.md) for what a watch is.

## `Subscription.active`

A subscription is **active** when its server is real (not a preview) and has the
source's plugin enabled. Each source in
`Feeds.sources` names its watcher classes and its sub-plugin key (`Feeds::Steam`:
`Integrations::Steam::NewsWatcher`, `:steam`), so a new source is one class and one
entry there. `Feeds::Subscription` is registered as a demand source in
`config/initializers/integrations.rb`, and a watch is polled only while an active
subscription points at it.

Turning a plugin off keeps the subscription rows: the server's choices survive, the
subscription goes inactive, and the watch stops being polled once no active
subscription is left.

`Subscription.demanding(event_types)` narrows `active` to subscriptions that follow any of
those event types; `AnnounceJob` and `Watch.demanding` build on it.

## Purge

`ServerConfiguration has_many :feed_subscriptions, dependent: :destroy`. Destroy rather
than delete so each subscription's `subscribed_events` and `posts` go with it; its
`steam_settings` row goes with it too (`dependent: :delete`). That is the guild
purge; there is no separate path. The watch itself is shared between servers and is
removed by the orphan prune once nothing references it.

## Posting

    RecordObservation -> Bus -> AnnounceJob(event) -> PostJob(subscription, event) -> Posts::Create

- `Feeds::AnnounceJob` is the bus handler for the three Steam news event classes. It
  enqueues one `Feeds::PostJob` per `active` subscription on the event's watch that has
  a `feed_subscribed_events` row for the event's post type and no `Post` for its story
  yet (a stream's title edits would otherwise queue one dead job per follow each).
- `Feeds::PostJob` checks, in order, that the subscription is still `active`, that it has
  no `Post` for the story yet, that `Feeds::StoryPick` finds the event eligible (its type
  is followed and it was published at or after that type's `subscribed_since`), and that no
  better eligible copy of the story exists. Then it calls `Ops::Feeds::Posts::Create`.
- Both jobs serialize with `limits_concurrency`: `AnnounceJob` per watch and `PostJob`
  per subscription. `Dispatch` enqueues a poll's events oldest first, and Solid Queue
  releases blocked jobs in enqueue order, so posts come out in time order. A post that
  fails and retries can land late. One key per subscription also covers two copies of
  one story.
- Both jobs include `ReportsExhaustion`: after 9 failed attempts (about 2.5 hours of
  backoff, so a Discord outage delays a post instead of dropping it) it enqueues
  `ReportExhaustedJob`, which DMs the bot owner the job and its error, and re-raises so
  the failed job stays in Solid Queue and can be retried by hand. `NotifiesOwner` retries
  10 times (about 4 hours), so the DM still arrives after the outage that exhausted the
  job. `discard_on` for a
  deleted event, channel or permission wins over the retry.
- `Ops::Feeds::Posts::Create` is subject-first (see
  [../bot/message-rendering.md](../bot/message-rendering.md)): it sends the subject as
  plain content, allowing only the role the source names (`role_id_for`) to ping, then converts the
  message into the card with the default suppressed mentions, all through
  `Components.create_with_subject` with `fallback: announcement.fallback`. The card
  carries untrusted post text, so nothing in it can ping. The `Post` is written first, as
  the claim, and released again only if the create raises; once the message exists the
  claim is kept. It posts to `subscription.channel_for(event.type)` and stores that
  channel on the `Post`. Edits and retractions use the stored channel; a revive sends
  a new message, so it goes to `channel_for` again and stores that.
  When the conversion fails, the plain message is edited to
  `Announcement#fallback`: the subject cut so that the whole link still fits in 2000
  characters.

## Revising a post

    Twitch::Streams::Transition -> Events::Record -> Bus -> ReviseJob(event) -> RevisePostJob(post, event) -> Posts::Revise

- `Feeds::ReviseJob` is the bus handler for `StreamUpdated`, `StreamSampled` and
  `StreamEnded`. It
  enqueues one `Feeds::RevisePostJob` per sent post (`message_id` set) or retracted post
  (`retracted_at` set) of the event's story on an `active` subscription of the event's watch.
- `Ops::Feeds::Posts::Revise` edits only when the event is the story's latest, so a
  retried older refresh never overwrites a newer one. The end edit runs on
  `RevisePostJob`'s per-post key, so a refresh that passed `latest?` finishes before it.
  It re-renders through the source's `announcement` and edits with mentions suppressed,
  so nothing pings again (`Components.edit`). When the source `retract?`s the event, it
  deletes the message, clears `message_id` and sets `retracted_at` instead. A post with no
  `message_id` but a `retracted_at` is sent again (`Feeds::AnnouncementMessage`, the same
  send `Posts::Create` uses, with mentions suppressed) when the source `revive?`s the event.
- A message that can no longer be edited (a human deleted it, the channel is gone or the
  bot lost its permission) clears `message_id`, so later refreshes skip the post.

## Stories

One story can arrive as several events: the same title in two Steam feeds within
15 minutes gets different `subject_key`s but one `story_key`
(`Integrations::Steam::Stories`). A subscription that follows both types must post it
once, by two guards:

- `Feeds::StoryPick` ranks the eligible copies of a story, those that occurred at or
  after their type's `subscribed_since`: a copy that is not `secondary` beats one that
  is, then the earliest `occurred_at`, then the lowest `id`. `secondary` is a class
  attribute on `Integrations::Event`; `ArticlePublished` sets it, because a Steam
  article is second-hand coverage of the first-party post. A job posts only when its
  event is the best eligible copy. A subscription that follows articles only gets the
  article. Ranking applies to the copies already stored when the job runs: a better copy that arrives in a later poll is skipped, because the
  story was already posted. Copies stored before the subscription's settings row last
  changed do not compete with the job's own event: their jobs judged them under the old
  settings, so a copy turned down then (a stream under a floor since lowered) would
  otherwise block every later copy.
- The unique `[subscription_id, story_key]` on `feed_posts` and the `exists?` check in
  `PostJob` are the backstop for a retry or a second delivery.

## Following since

`feed_subscribed_events.subscribed_since` is the gate that keeps a server from receiving
posts published before it followed that kind of post. It defaults to the time the row
is created. A post published earlier (`Integrations::Event#published_at`: `occurred_at`,
or a stream's `started_at` for every event of that stream) is never eligible, so a server
that follows a channel mid-stream waits for its next stream instead of being pinged at
the next title edit. `StoryPick`
ignores it when ranking, so a copy the subscription could never have received cannot
displace one it could.

`Ops::Feeds::SubscribedEvents::Resume` resets it to now for the server's subscriptions
when a source plugin is enabled again (the subscriptions on that source's watches). Off means off: re-enabling must not post what was published
while it was off. Editing a subscription does not reset it.

It replaces priming. A watch stores whatever is fresh and not yet stored, and the gate decides
what a server gets, so a fresh or long-unpolled watch never replays its backlog.

## Language

A copy is eligible only if its subscription accepts its language
(`source.accepts?`, which for Steam checks `Settings#accepts_language?`; a copy of
unknown language always passes). The check lives in `StoryPick`, not `AnnounceJob`, so a story's copy in an accepted language
still wins when its primary copy is filtered out.

## What a post looks like

`Feeds::Announcement` is the shared base: subject, fallback, lead line, mentions and the
card frame with the source's accent colour and link button. `Feeds::Steam::Announcement`
and `Feeds::Twitch::Announcement` fill in tokens, blocks, url and link label.
The rest of this section describes the Steam renderer, which builds both messages.

The **subject** is the plain first message, so it is also the push-notification text.
It is the role mention plus the notification text, stripped and cut to 2000 characters.
The notification text is a separate per-type template, the subscribed event's
`notification_template`, used only here. `NULL` means the source's
`default_notification` (for Steam `<game> · <type>: <title>`), and a submitted default is
stored as `NULL` so later changes to the default reach it. A text that renders blank
falls back to the default. Steam's default is built from `TYPE_LABELS`, the same label
as the card eyebrow. A migration copied existing custom messages into the notification
text, so existing pushes did not change. The custom message is optional and empty by
default. It is the subscribed event's `template` filled by `TemplateText`, with the
same tokens as the notification
text, `title` included. It never touches the subject. A stored template that still has
`{url}` from before that token was removed renders it literally.

The **fallback** content, used when the card conversion fails, keeps the custom message
line: role and message, then the notification text, then the link.

The type in the eyebrow comes from `Feeds::Steam::Announcement::TYPE_LABELS`
(`Patch notes`, `Announcement`). Articles fall back to their feed label, such as
`Team Fortress 2 · Rock Paper Shotgun`.

The **card** replaces the subject message. When there is a role mention or a custom
message, they sit on a lead line above the container, outside it. The container holds a
section with the eyebrow (`-# <game> · <type>`) and the title as a heading (cut to 256
characters), with the game's artwork as the section thumbnail (plain texts when there is
none), then the body excerpt, the post's first image when it has one, and a link button to
the original below it.

The thumbnail is the game's Steam hero capsule
(`Integrations::Steam::StoreItems#hero_capsule_url`), downloaded through
`Steam::Client#get_bytes`. Discord crops thumbnails to a square, so `Feeds::SquareImage`
pads it to a transparent square WebP. `Feeds::Steam::Thumbnail` caches the URL for a day
per game and the padded image for a day per URL (Steam's URL carries a hash that changes
with the art), so a story followed by many servers is fetched once. A failed lookup or
download is cached as nil for 10 minutes under its own key (`Feeds::CachedFetch`, shared
with the Twitch box art). libvips runs with untrusted loaders blocked
(`config/initializers/vips.rb`). `Feeds::Steam::Announcement#attachments` uploads the image
with the message as `thumbnail.webp`, which the section references as `attachment://thumbnail.webp`. On any
failure the card posts without a thumbnail. The web preview shows no thumbnail.

**Body length** is a per-subscription setting. `preview` (the default) keeps about 500
characters and `full` about 3500, under Discord's 4000 for the whole message.
The lead line, eyebrow and heading share Discord's 4000-character text budget
(`Feeds::Steam::Announcement::TEXT_LIMIT`) with the excerpt: `Feeds::Steam::Announcement` passes `Excerpt` the room
left after those three, and the excerpt shrinks to fit.
`Feeds::Excerpt` takes the body length setting and looks up the limit itself. Past it,
it cuts at the last paragraph break (when that keeps at least half the limit), else the
last line break (same rule), else the last space, and appends "…". A cut that leaves a code fence open closes it
first, with the "…" on the line after.

## Retention

`Ops::Feeds::Posts::Prune` runs daily at 5:40 and deletes posts older than 14 days
(`Ops::Integrations::Prune::RETENTION`), the same age the events they came from are
pruned at. A server's posts are deleted with its subscriptions (`dependent:
:delete_all`).
