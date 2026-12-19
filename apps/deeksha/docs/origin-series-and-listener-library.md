# Deeksha series listens and listener library

Origin serves catalog counts, saved series, and playback progress for Deeksha. Use the [Origin listener API handoff](https://github.com/shetty456/origin/blob/553261c/docs/deeksha-listener-library.md) for API payloads, the database migration, and sample fixture setup.

## Product behavior

- Home, Search, and series detail show episode counts and cumulative qualified listens. Reading-only episodes count toward the episode total.
- A listen qualifies after five seconds of actual playback. Audio shorter than five seconds qualifies at natural completion, with a 500 ms tolerance. Count each episode once per listening session. Resume within 30 minutes of inactivity retains the session, and a later session can count again.
- A series view records that a signed-in user opened the detail screen. Origin counts distinct viewers and listeners for internal reporting. Quick-play can earn a listen without a series view.
- Saved series follow the user’s account. Continue listening shows unfinished episodes and their current positions. Users can explicitly confirm ownership before importing a legacy library from their device.

## Acceptance checks

| Scenario | Expected result |
| --- | --- |
| Load Home or Search, then open a series twice | Catalog fetches leave counts unchanged; opening the detail records one distinct viewer. |
| Play five seconds from Home quick-play and retry the same submission | One listen; a later qualifying session can add another. |
| Seek ahead, buffer, fail to start, or open a reading-only episode | Zero audio listens. |
| Naturally finish a three-second episode | One qualified listen. |
| Save on device A, then open Profile and unsave on device B | The saved series follows the account and stays removed after a refresh. |
| Pause on A, resume and finish on B, then reconnect A with a stale checkpoint | B resumes at the recorded position; the stale checkpoint cannot bring the completed episode back. |
| Switch accounts on a shared device | The new account sees its own library. Legacy data is imported only after ownership confirmation. |
| Sign in with a saved library spanning multiple pages | Saved series remain discoverable beyond the first page. |

Run `make run-deeksha-web` against the migrated local Origin fixture. For Compose, use `make run-deeksha-web API_BASE_URL=http://localhost:8000/api/v1/`. Use two signed-in devices to verify cross-device resume and save behavior.
