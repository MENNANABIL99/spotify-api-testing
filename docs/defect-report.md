# Defect and observation report - Spotify Web API

**Project:** Spotify Web API test suite
**Environment:** `https://api.spotify.com/v1` and `https://accounts.spotify.com/api/token` (Spotify production, Personal tier)
**Test run:** 24 December 2026
**Scope:** public catalogue reads and the OAuth Client Credentials flow. User-scoped endpoints, playback and write operations are out of scope (see `test-cases.md`).

## Summary

| | Count |
| --- | --- |
| Confirmed product defects | 0 |
| Behavioural observations, reproduced on the live API | 4 |
| Documented contract changes and risks to plan for | 6 |
| Checks still to record on a full authenticated run | 7 |

Nothing in this report is a guess about how the API "should" work. Section 1 is what the live API actually returned, and `scripts/no-credentials-checks.sh` reproduces every line of it without needing a Spotify account. Section 2 comes from Spotify's own reference pages and changelog, with the source links. Section 3 lists what is still open, with the request that answers each one.

Severity here is about client impact, not about how annoyed a user gets: **High** means a client would misbehave, **Medium** means it costs extra code or hides a problem, **Low** is a clarity issue.

---

## Section 1 - Verified observations

Reproduce all four with `bash scripts/no-credentials-checks.sh`.

### OBS-01 - The 401 body does not say whether the token was missing, empty or invalid

**Severity:** Medium
**Endpoint:** any `api.spotify.com` resource
**Reproducible:** yes, 100%

A request with no `Authorization` header, a request with `Authorization: Bearer` and nothing after it, and a request with a made-up token all return the same JSON:

```json
{ "error": { "status": 401, "message": "Missing/invalid/expired access token" } }
```

All four are only distinguishable in the `WWW-Authenticate` response header:

| Request | Status | `WWW-Authenticate` |
| --- | --- | --- |
| No `Authorization` header | 401 | `Bearer realm="spotify", error="missing_token", error_description="No token provided"` |
| `Authorization: Bearer` (empty) | 401 | `Bearer realm="spotify", error="invalid_token", error_description="Invalid access token"` |
| `Authorization: Bearer invalidtoken123` | 401 | `Bearer realm="spotify", error="invalid_token", error_description="Invalid access token"` |
| `Authorization: Basic Zm9vOmJhcg==` | 401 | `Bearer realm="spotify", error="invalid_token", error_description="Invalid access token"` |

**Why it matters:** Spotify's own API guide tells clients to branch on structured fields. A client that reads the JSON body cannot tell "you never sent a token" (fix the request) from "your token expired" (refresh it), and will pick the wrong recovery path. The message also covers three states in one string.
**Workaround for a client:** read the `error` parameter from `WWW-Authenticate`, not the body.
**Suggestion for Spotify:** add a machine-readable reason to the JSON body, the way the token endpoint already does.

### OBS-02 - The token endpoint answers a wrong method with an HTML page

**Severity:** Medium
**Endpoint:** `GET https://accounts.spotify.com/api/token`
**Reproducible:** yes, 100%

```
HTTP/2 405
content-type: text/html

<!DOCTYPE html> ... <title>Error - Spotify</title> ...
```

**Why it matters:** the whole Web API answers in JSON, so a client with a shared "parse the error body" helper will throw a parse error instead of reporting a 405. This is the one place in the flow where the error format changes without warning.
**Suggestion:** return the same JSON error shape with `status: 405`.

### OBS-03 - The token endpoint's error shape is not consistent between cases

**Severity:** Low
**Endpoint:** `POST https://accounts.spotify.com/api/token`
**Reproducible:** yes, 100%

| Case | Body |
| --- | --- |
| Wrong client id or secret | `{"error":"invalid_client","error_description":"Invalid client"}` |
| No `grant_type` | `{"error":"unsupported_grant_type","error_description":"grant_type parameter is missing"}` |
| `grant_type=password` | `{"error":"unsupported_grant_type"}` |

Two different failures of the same kind (an unsupported grant type) return the same `error` value, one with a description and one without, and the description is the only thing that separates "you forgot the field" from "this flow is not allowed".

**Why it matters:** client code has to treat `error_description` as optional and cannot distinguish the two causes without string matching.
**Suggestion:** always include `error_description`, and use distinct `error` values.

### OBS-04 - An unknown path returns 410 Gone with an empty message

**Severity:** Low
**Endpoint:** `GET https://api.spotify.com/v1/notarealendpoint` (no token)
**Reproducible:** yes, 100%

```
HTTP/2 410
content-type: application/json

{ "error": { "status": 410, "message": "" } }
```

Two things stand out. A path that never existed is reported as **410 Gone**, which normally means "this used to exist and was removed", not 404. And `message` is an empty string, which breaks the pattern every other error follows.

**Why it matters:** uptime and smoke checks often alert on 4xx families. A typo in a path would look like a deliberately retired endpoint. Logs that print `error.message` record nothing useful.
**Suggestion:** return 404 with a message naming the path.

---

## Section 2 - Documented contract changes and risks

These are real changes in the API contract, taken from Spotify's current reference and changelog (links at the end). They are not defects in today's API, but each one breaks a client that was written against last year's documentation, which is exactly the kind of thing a test suite should catch.

### OBS-05 - Search now caps `limit` at 10 and defaults to 5

**Severity:** High for existing clients
**Source:** Web API changelog, February 2026

The maximum was 50 and the default was 20. A client that asked for 50 results and paged through them now gets at most 10 per page, and any client that relied on the default now gets a quarter of the results per call. Paging logic built on the old numbers silently under-reads. Request 6.1 records what the API does today with `limit=50`: reject it or clamp it.

### OBS-06 - Playlist `tracks` became `items`, and the old path was removed

**Severity:** High for existing clients
**Source:** Web API changelog, February 2026

`GET /playlists/{id}/tracks` was replaced by `GET /playlists/{id}/items`, and the `tracks` object in a playlist response became `items`. A client still calling the old path gets an error (request 5.5 records which one). The nested object also changed: `tracks.tracks.track` became `items.items.item`. Any client that reads `.tracks.items[0].track` now reads nothing.

### OBS-07 - Spotify-owned editorial playlists are visible but not readable

**Severity:** Medium
**Source:** Get Playlist and Get Playlist Items reference pages

- `GET /playlists/{id}` for an editorial playlist returns 200 but **omits the `items` object**.
- `GET /playlists/{id}/items` for the same playlist returns **404**.

The same resource is present in one response and absent in the next. A client that trusts the 200 and reads `items.total` crashes on an undefined value; one that checks the metadata before fetching contents gets contradictory answers. Requests 3.1 and 3.2 in the collection are written to surface this if you point `playlist_id` at an editorial playlist.

### OBS-08 - The artist object lost `followers` and `popularity`

**Severity:** Medium
**Source:** Web API changelog, February 2026, and the current Personal-tier Artist schema

The February 2026 platform update removed `followers` and `popularity` from the Artist object. Some fields came back for the Personal tier in December 2026 (album `label` and `available_markets`, track `available_markets`), but these two did not: the current Artist schema contains only `external_urls`, `href`, `id`, `images`, `name`, `type` and `uri`. A client that renders a follower count has to handle the field being gone, not empty. Request 5.4 records whether your app still receives them.

### OBS-09 - One status code covers two very different limits

**Severity:** Medium
**Source:** Quotas & Rate Limits, Personal tier

Both a short-term rate limit and an exhausted account quota return **429**. They are separated only by `error.reason`, which is `QUOTA_EXCEEDED` for the quota case and absent for a rate limit, and both carry `Retry-After`. The quota bucket groupings and their limits are explicitly not published. For a tester this is a case where the same status code needs two different responses from the client: wait and retry for a rate limit, stop and show a message for a quota. It is also not testable to a precise boundary from outside, which is why TC-079 and TC-080 are manual.

### OBS-10 - The reference contradicts itself on the `limit` minimum

**Severity:** Low (documentation defect)
**Source:** Get Album Tracks and Get Artist's Albums reference pages

Both pages describe the `limit` parameter as **"Minimum: 1"** and then give its range as **"0 - 50"** (album tracks) and **"0 - 10"** (artist albums). A tester reading the page cannot tell whether `limit=0` is a valid request or a mistake. Request 6.2 sends `limit=0` and records the answer, which settles it for the suite even if the page stays wrong.

---

## Section 3 - Open on the first authenticated run

These need a Client ID and Client Secret, so they are the first thing to record when you run the collection with your own credentials. Each row names the request that answers it.

| Request | Question | Where the answer goes |
| --- | --- | --- |
| 5.4 Artist object - deprecated fields probe | Are `followers` and `popularity` still returned to a Personal-tier app? | OBS-08 |
| 5.5 Removed endpoint probe | What status does `/playlists/{id}/tracks` return now: 404, 410 or 400? | OBS-06 |
| 6.1 Probe - search limit above max | Does `limit=50` get rejected or clamped to 10? | OBS-05 |
| 6.2 Probe - album tracks limit=0 | Is `limit=0` accepted, and what comes back? | OBS-10 |
| 6.3 Probe - query over max length | Is a 251-character `q` rejected? | New observation |
| 6.5 Probe - `/me` with app-only token | 401 or 403? The message matters for clients that mix up the two flows. | New observation |
| 3.1 / 3.2 Playlists | Does an editorial playlist behave as described in OBS-07? | OBS-07 |

## Section 4 - What this report does not claim

- **No product defects are confirmed.** Four behaviours are worth reporting to the provider; none of them breaks the documented happy path.
- **Folders 1 to 3 of the collection were not executed for this report**, because they need a Personal-tier Client ID and Secret. Their assertions are written against Spotify's current reference for the Personal tier, and the fields they check are the ones the reference marks as required.
- **Nothing here is a security finding.** Token handling was checked for correct rejection, not for weaknesses.

## Section 5 - Template for a new defect

```
ID:            DEF-0X
Title:         <what is wrong, in one line>
Endpoint:      GET /v1/...
Environment:   Personal tier, api.spotify.com, <date and time with timezone>
Precondition:  <token state, ids used>
Steps:         1. ... 2. ... 3. ...
Expected:      <what the reference says>
Actual:        <status, headers, body - paste the real values>
Evidence:      <screenshot, request name, or Newman report line>
Severity:      High / Medium / Low
Impact:        <which client behaviour breaks>
Reproducible:  Always / Intermittent (how many of how many attempts)
```

## Sources

All read on 24 December 2026:

- Authorization concepts: https://developer.spotify.com/documentation/web-api/concepts/authorization
- Client Credentials flow (Personal): https://developer.spotify.com/personal/documentation/web-api/concepts/client-credentials-flow
- API calls, status codes and error shapes: https://developer.spotify.com/documentation/web-api/concepts/api-calls
- Access tiers: https://developer.spotify.com/personal/documentation/web-api/concepts/access-tiers
- Quotas and rate limits: https://developer.spotify.com/personal/documentation/web-api/concepts/rate-limits
- Search reference: https://developer.spotify.com/personal/documentation/web-api/reference/search
- Get Playlist: https://developer.spotify.com/personal/documentation/web-api/reference/get-playlist
- Get Playlist Items: https://developer.spotify.com/personal/documentation/web-api/reference/get-playlists-items
- Get Album Tracks: https://developer.spotify.com/personal/documentation/web-api/reference/get-an-albums-tracks
- Get Artist's Albums: https://developer.spotify.com/personal/documentation/web-api/reference/get-an-artists-albums
- Changelog, February 2026: https://developer.spotify.com/personal/documentation/web-api/references/changes/february-2026
- Changelog, December 2026: https://developer.spotify.com/personal/documentation/web-api/references/changes/december-2026
