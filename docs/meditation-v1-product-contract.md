# Meditation V1 shared product contract

**Status:** Engineering kickoff draft. The founder context is the source of product intent; choices marked **Proposed** below need founder review before beta release. “Meditation” is a working name. This contract is shared by the [backend](meditation-v1-backend-spec.md) and [frontend](meditation-v1-frontend-spec.md) specifications.

## Product objective

Help people who intend to meditate return to a simple breath-awareness practice consistently. The first product is a private, Android-first meditation activity tracker. The long-term product is a global, practice-first spiritual social network. V1 tests habit formation before investing in a feed or communities.

**Primary outcome, proposed:** Weekly returning practitioners: users with a qualifying meditation session on at least two distinct local dates in the trailing seven days. Track next-day, day-7, and day-30 practice retention separately. Time in app and total meditation minutes are diagnostic metrics, not the primary objective.

## Confirmed rules from the founder

- The first meaningful action is an open-ended breath-awareness meditation with simple instructions and gentle background music. No initial goal, experience questionnaire, mandatory duration, or countdown.
- The first actual session establishes the initial baseline. Do not ask users to set it or describe the observation as a test.
- Users may stop whenever they wish and meditate multiple times a day. Ending before a suggestion is never displayed as failure.
- Subsequent duration suggestions adapt to observed behaviour and may rise, fall, or stay level. The system must favor comfort and future participation over length.
- Habit rewards depend on showing up, not completing a suggested duration. A longer session never makes someone more spiritual or earns a larger daily participation reward.
- Practice records, original baseline, current capacity estimate, recommendations, coin balance, and achievements are distinct data concepts.
- The product is inclusive across spiritual traditions. Individual practice data and reflections remain private by default.
- No meditation content library, video, cryptocurrency, cash-out, physical marketplace, or sophisticated social network is part of the first release.

## Proposed V1 decisions for engineering kickoff

These defaults make the two engineering specs implementable. They are not claims that the founder already approved every detail.

| Decision | Proposed V1 rule | Why / review point |
| --- | --- | --- |
| Authentication | Allow the first session before Google sign-in; save it durably on the device, then offer sign-in to sync and preserve history. | Preserves immediate FTUX. Founder may instead require sign-in first. |
| Qualifying practice | An intentionally ended session of at least 30 active seconds qualifies. Shorter attempts are stored as attempts but do not set baseline or trigger daily rewards. | Includes the founder's 45-second example while limiting accidental starts. Threshold is configurable. Never call a short attempt a failure. |
| Session mode | Every session is open-ended. After FTUX, show an optional suggestion and play a gentle bell at that time; users may continue or stop. The bell can be disabled. | Maintains freedom while testing recommendations. |
| Interruption | Phone-call/audio-focus interruption pauses session timing and music. Screen lock may continue a session. If the process dies, recover only the last durable active-time checkpoint; ask the user whether to save or discard the interrupted attempt. | Avoids fabricating practice time after a crash. |
| Offline | A session can start and finish offline. Local records sync after sign-in/connectivity. Server-derived recommendations and coin balance show last known values until sync. | Meditation must not depend on a network connection. |
| Music | Bundle one licensed or owned gentle loop for the first release. Music is optional and has a mute control. | Avoids a content service and makes FTUX work offline. Asset/licence must be supplied. |
| Recommendation | Use a transparent, bounded rule-based algorithm; store its version and inputs. The original baseline is immutable; current capacity and next suggestion are recomputed from qualifying sessions. | V1 needs no AI or machine learning. Exact tuning remains adjustable. |
| Coins | Give an initial endowment and at most one participation reward per local day. Implement an auditable ledger. Build inactivity-loss support behind a disabled feature flag until amounts, grace, utility, and copy are approved. | Tests rewards without silently launching a pressure mechanism. |
| Rewards | Show coins and a small set of non-spendable practice milestones. No shop, gifting, coin purchases, or randomized paid rewards. | Separates recognition from spendable balance. Founder must decide whether coins have enough initial meaning. |
| Social | Private profile only. No public feed, followers, cohorts, comments, comparisons, or communities in V1. | Keeps the first experiment focused on consistent practice. |

## Shared session and data language

- **Attempt:** A started meditation timer, including accidental or interrupted starts.
- **Qualifying session:** An attempt meeting the configurable minimum active duration and intentionally saved by the user. It contributes to the baseline, recommendations, progress, and once-per-day participation reward.
- **Practice day:** A local calendar day derived from the user's IANA time zone captured when a qualifying session ends. Multiple sessions on that day count once for participation rewards and once for practice-day consistency; all valid session durations still contribute to daily total time.
- **Original baseline:** Duration of the first qualifying session. Never overwritten.
- **Current capacity:** Backend estimate of a comfortable continuous sitting duration from recent qualifying sessions. It is not a spiritual score.
- **Suggestion:** Optional duration shown before a session. Reaching it may trigger a bell, never an automatic stop.
- **Early end:** Stopping before a suggestion. It remains a qualifying session if it meets the minimum active duration; optional comfort feedback helps distinguish discomfort from interruption.
- **Coin event:** Immutable, server-authoritative ledger record for initial grant, daily participation, correction, or future inactivity loss. Coin transactions are idempotent. No financial value is implied.

## V1 exclusions and later hooks

Keep future practice types possible through a `practice_type` field, initially `breath_awareness`. Keep future social identity separate from private practice records. Do not build generic social, inventory, AI, or marketplace frameworks now. A text-only feed, peer discovery, practice cohorts, social sharing, communities, and virtual gifts require a later product and moderation specification.

## Founder decisions required before beta

1. Approve or change the proposed 30-second qualifying threshold, guest-first sign-in, optional bell, and offline behaviour.
2. Set the initial coin grant, daily reward, inactivity-loss threshold, grace/recovery rule, and a meaningful initial coin use; decide whether the loss experiment is enabled at beta.
3. Approve the initial recommendation rule and whether one-tap comfort feedback is shown after sessions.
4. Supply or license the background music and approve its default volume/loop behaviour.
5. Confirm launch geography, minimum age/audience, privacy notice, data retention/deletion, and notification policy.

These decisions are explicit release gates. They do not block the engineers from building the session, sync, ledger, and API foundations against configurable values.
