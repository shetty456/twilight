# Deeksha series listens and account library — Origin implementation request

**Audience** — Origin stories backend engineer and Deeksha frontend engineer
**Status** — Proposed API contract for backend implementation and review. Flutter integration follows backend acceptance.
**First release** — Give listeners a credible popularity signal, preserve saved series across devices, and resume an unfinished episode from the right position.

## Product decisions

- The public series metric is **cumulative qualified listens**. A label such as “1.2K listens” includes repeat listening on different occasions. Count each episode once per listening session. Listening to two episodes in a series can contribute two listens.
- Keep distinct listeners per series internally as a measure of reach. Keep distinct series-page viewers internally as a measure of discovery. Home quick-play can produce a listen without a series-page view.
- A save means the user currently has the series in their library. A unique account/series relationship supports a future aggregate save count. The first public card needs only episode count and listens.
- Reading-only episodes count toward published episode totals. Opening a script produces no audio listen. Comments, ratings, reader rankings and progress heartbeats in Mixpanel are outside this delivery.
- Origin owns these product records. The app can use local data for fast rendering and offline writes. No Mixpanel integration is required to serve the UI.

## Existing behavior to preserve

All paths below are relative to `/api/v1/`. Existing story reads require authentication. The app consumes series, nested episodes, and temporary media URLs. Home and Search browse series. Home also launches the player directly. Series detail lists ordered episodes, and Profile exposes saved stories and recent listening.

Origin already supports both GET and POST on `stories/playback-progress/`. It stores one row per account and episode with `progress_seconds` and `last_updated`, ordered newest first. Deeksha currently posts positions but restores its UI from shared preferences. The current player normally writes locally after 10 seconds of position advancement and remotely after 30, also saving on pause. A seek can advance position without any corresponding listening time.

Local key `deeksha.listener/library` (namespace/key) holds saved series snapshots and up to 20 recent unfinished episodes with series, episode, position, duration and update time. The local library has no account ID. The player removes finished items from recents locally. A refresh from raw server progress could otherwise resurrect them. Implementation references: [Flutter library](../lib/features/listener/listener_library.dart), [playback](../lib/features/stories/story_playback.dart), [Origin client](../lib/data/origin_repository.dart). In Origin, inspect `backend/products/stories/{models.py,api/urls.py,api/views.py,api/serializers.py}`.

## Flow and API contract

The following additions are proposals. Retain existing routes, fields and response shapes for installed builds. Examples use short symbolic IDs for readability; use the existing UUID types on the wire.

| Flow | Origin operation | Frontend outcome |
| --- | --- | --- |
| Home cards, featured series, search results | Extend existing series list and detail serializers | Render episode count and listens from one catalog response |
| Open series details | Record a unique view for the authenticated account and series | Measure discovery independently of prefetches or quick-play |
| Start or resume audio | Record a qualified listen after actual audio playback | Count genuine activity even when series detail was bypassed |
| Save or unsave | Set or remove the account’s saved-series membership | Same library on both devices |
| Open Home, Profile or series detail | Fetch saved series and recent unfinished episodes | Restore personal state, including each series’ most recent unfinished episode |
| Pause, seek, finish or replay | Upsert versioned account progress | Resume correctly after reinstall, offline retry or a device switch |

### 1. Catalog summaries

Extend `GET stories/series/` and `GET stories/series/{series_id}/` with the same additive object:

```json
{"stats":{"active_episode_count":12,"audio_episode_count":9,"total_audio_seconds":4320,"listen_count":1200}}
```

Count active, user-accessible episodes. Audio episode count includes only published audio episodes. Total duration is the sum of known audio durations in seconds; return null when any published audio duration is unknown, and zero when the series has no audio. Use integers for counts, including genuine zeros. Flutter owns localization, rounding and whether a small count merits display. Populate the list in a bounded number of queries per page. Personal library fields must never leak through a shared catalog cache.

### 2. Series views and qualified listens

**Series view.** Proposed `PUT stories/me/viewed-series/{series_id}/`, empty body, success 204. Flutter calls this when the detail screen becomes visible. Store one distinct viewer per account and series. Repeated opens and retries are harmless. Catalog reads, searches, artwork downloads and background refreshes have no counting side effects.

**Listen.** Proposed `POST stories/episodes/{episode_id}/listens/`. Flutter sends a single qualification record once the player has rendered 5 seconds of playback, accumulating across pauses within the session. For an episode under 5 seconds, natural completion qualifies after playback of its full duration, allowing normal rounding tolerance. Seeking to the end, waiting for media, replaying a network request and loading a read-only episode do not qualify.

```json
{"session_id":"uuid","played_ms":5240,"naturally_completed":false}
```

Use a client-generated UUID for the listening session. As a proposed session boundary, retain it through interruptions, retries, app restoration and resumes within 30 minutes of inactivity. Start a new session on a later return after that interval. Midnight alone has no significance. Track elapsed playing time separately from playhead position. Use the same ID for an offline retry.

Origin derives the account from auth and the series from the episode. Validate audio eligibility, finite nonnegative elapsed time and the qualification rule against known duration. For unknown duration, require 5 seconds until reliable duration metadata exists. Client playback reports are evidence supplied by the player; the server can validate consistency but cannot independently verify audible output. Apply ordinary per-account throttling.

Enforce uniqueness on (account, episode, session). Return 201 on first insert and 200 on repeat with the same logical qualification. Persist or derive `listen_count` so a duplicate or concurrent submission never increments twice. Distinct listeners are counted across all episodes in the series. Old progress, including positions beyond 5 seconds, supplies **no historical listen count**. A stats-write failure must never block playback.

### 3. Saved series and personal library reads

- `PUT stories/me/saved-series/{series_id}/` saves; `DELETE` removes. Return 204 on success, including repeated identical operations. Enforce one membership per account and series and retain the original save time on duplicate saves.
- `GET stories/me/saved-series/` returns `results` containing `series` catalog summaries and `saved_at`, newest first, with a pagination cursor. For Home or Search, provide an account-scoped batch membership lookup for the visible series IDs or an equivalent authenticated `is_saved` field. Avoid one request per card or inferring “unsaved” from page one.
- `GET stories/me/continue-listening/` returns the latest 20 unfinished, visible episodes by default. Each item includes a current series summary and a lightweight episode summary, `position_seconds`, nullable `duration_seconds`, `updated_at`, and `revision`. Omit full scripts and ephemeral media URLs. Use the existing episode/media routes when opening playback. Provide a series filter for detail and quick-play so an older resume point is still discoverable outside the latest 20.
- Scope all reads and mutations to the signed-in account. Filter removed or unpublished content out of library responses. Support unsaving a previously saved series even if it has since been unpublished.

### 4. Progress, completion and conflicts

Extend the existing progress contract. Preserve legacy seconds-only POST requests and user-scoped GET. Proposed upgraded write:

```json
{"episode_id":"uuid","progress_seconds":89.5,"state":"in_progress","base_revision":4,"mutation_id":"uuid"}
```

Return the canonical position, state, revision and server update time. Use revision zero for a new record. A completion write marks `completed`, removes the item from Continue listening, and retains completion independently of the last position. An explicit new replay can reopen the record using the current revision. A legitimate backward seek from the current revision must be accepted.

Use atomic compare-and-set for upgraded writes. A retried mutation returns its original outcome. Return 409 with current canonical state on stale writes. The offline client must reconcile before further writes and must not blindly resubmit stale progress against the new revision. For legacy writes, preserve normal position saving but protect a newer explicit completion from being reopened by a seconds-only payload. Keep existing duration bounds. Test simultaneous first writes, completion versus a delayed checkpoint, and an explicit replay.

## Migration and rollout

1. Deploy additive Origin migrations and endpoints first. Treat old progress records as having unknown completion history. Exclude zero positions and, when duration is known, positions within the current player's three-second end tolerance from initial resume candidates. Verify against short episodes before backfill. Retain source rows, and document any rows whose historical completion cannot be established.
2. Import local saves only with a reliable ownership signal or explicit confirmation from the signed-in user. Authenticate every import, accept IDs rather than trusting cached content or signed URLs, and make replays idempotent. Import a local resume position only when Origin has no newer or completed state. Record completion of import per account and installation so reinstall/retry cannot restore deliberately removed items.
3. Flutter can then hydrate an account-scoped cache from Origin, queue offline operations and clear the local account cache on logout. Use immediate optimistic save/unsave feedback. Preserve user intent on failed writes and expose retry. Keep discovery stats best-effort.
4. Start collecting qualified listens before enabling the public label. Include the measurement start date in internal reporting. Communicate that older app builds do not report qualified listens. Verify deletion of account-linked saves, progress, views and receipt records under Origin’s account-deletion policy and document aggregate retention.

## Acceptance and backend handoff

| Test | Expected result |
| --- | --- |
| Load Home, search, prefetch details, then open a series twice | Catalog includes summaries; only the explicit view operation adds a unique viewer, once |
| Same account plays two episodes in a session and returns tomorrow for one | Three qualified listens, one distinct series listener |
| Seek to the end, request an expired URL, fail to start playback, or read text | Zero audio listens |
| Complete a 3-second audio episode naturally; retry its upload concurrently | One qualified listen |
| Save on A, view on B, unsave twice, refresh A | One membership followed by none; no duplicate or stale public save total |
| Pause on A, resume on B, finish on B, reconnect A with old progress | Correct resume position; completed episode stays out of Continue listening |
| Intentional backward seek, then replay a completed episode | Newer intentional position is respected; replay starts normally |
| Switch accounts on a shared phone; attempt to import unowned legacy data | No automatic cross-account import or exposure of another user's library |
| Old build posts seconds-only progress; new build reads the catalog | Existing routes work, no invented listens, explicit completion is preserved |
| Library spans multiple pages or series becomes unavailable | Saved indicators remain accurate, ordering is stable and unavailable content is omitted |

**Ready for Flutter integration** means Origin provides the deployed test base URL, migration identifiers, authenticated request/response examples for the approved routes, pagination and conflict examples, and fixtures for an audio series, reading-only series, partially played episode and completed episode. Include passing tests for isolation, duplicate and concurrent writes, mixed client versions and catalog query behavior. Flag any contract changes against this document before Flutter adopts them.
