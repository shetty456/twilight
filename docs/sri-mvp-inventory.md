# Sri MVP reuse inventory

| Capability | Existing implementation | Decision |
| --- | --- | --- |
| App structure | `apps/template`, root Dart workspace | EXTEND with `apps/sri` |
| Phone OTP | Deeksha's Origin endpoint integration and shared `auth` token types | REUSE endpoint and token types; BUILD Sri screen and small product service |
| API client and token refresh | `packages/network` Dio client and JWT interceptor | REUSE |
| Secure token storage | `packages/storage` | REUSE |
| UI theme | `packages/ui` light/dark theme | REUSE with Sri color |
| State | Riverpod in existing apps | REUSE pattern for session and activity queries |
| Navigation | App-local widgets | BUILD two simple destinations, Today and Progress |
| Activity contract | Origin `/api/v1/sri/` endpoints | BUILD typed product repository |
| Local persistence and offline queue | No Sri implementation; backend has no offline sync contract | DEFER |
| Analytics and notifications | Shared analytics interface; no Sri server event/notification delivery | DEFER |

Sri's product-specific calls stay in `apps/sri`. Shared packages do not import the app. No new dependency category or competing API client was introduced.
