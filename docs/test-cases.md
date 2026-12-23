# Test cases - Spotify Web API

Every automated case has a matching check in the Postman collection, and the check carries the same case ID in its name. A failed test in the runner therefore points straight back to a row in this table.

**Totals:** 83 cases, of which 78 are automated in the collection and 5 are manual.

**How to read the columns**

- **Type**: Positive (happy path), Negative (must be refused), Boundary (a limit), Observation (record what the API does).
- **Priority**: High means a failure would break a real client or hide a security problem.
- **Automated by**: the request name in the collection, or *Manual*.

## Authentication and token endpoint

The Client Credentials flow, and what the token endpoint does with bad input.

| ID | Case | Endpoint | Type | Priority | Test data | Expected result | Automated by |
| --- | --- | --- | --- | --- | --- | --- | --- |
| TC-001 | Access token request returns 200 | `POST /api/token` | Positive | High | Valid client_id / client_secret, grant_type=client_credentials | HTTP 200 | 0.1 Get access token (client credentials) |
| TC-002 | Access token response is JSON | `POST /api/token` | Positive | Medium | Valid credentials | Content-Type contains application/json | 0.1 Get access token (client credentials) |
| TC-003 | Access token is a non-empty string | `POST /api/token` | Positive | High | Valid credentials | access_token present, string, longer than 20 characters | 0.1 Get access token (client credentials) |
| TC-004 | Token type is Bearer | `POST /api/token` | Positive | Medium | Valid credentials | token_type = Bearer | 0.1 Get access token (client credentials) |
| TC-005 | Access token lifetime is 3600 seconds | `POST /api/token` | Positive | Medium | Valid credentials | expires_in = 3600 | 0.1 Get access token (client credentials) |
| TC-006 | Client credentials flow returns no refresh token | `POST /api/token` | Positive | Low | Valid credentials | No refresh_token property in the body | 0.1 Get access token (client credentials) |
| TC-007 | Invalid client credentials rejected with 400 | `POST /api/token` | Negative | High | client_id=bogus, client_secret=bogus | HTTP 400 | 0.2 Token request - invalid client credentials |
| TC-008 | Invalid client credentials error code is invalid_client | `POST /api/token` | Negative | High | client_id=bogus, client_secret=bogus | error = invalid_client | 0.2 Token request - invalid client credentials |
| TC-009 | Invalid client credentials returns a description | `POST /api/token` | Negative | Low | client_id=bogus, client_secret=bogus | error_description is a non-empty string | 0.2 Token request - invalid client credentials |
| TC-010 | Missing grant_type rejected with 400 | `POST /api/token` | Negative | High | Valid Basic header, empty body | HTTP 400 | 0.3 Token request - missing grant_type |
| TC-011 | Missing grant_type error code is unsupported_grant_type | `POST /api/token` | Negative | Medium | Valid Basic header, empty body | error = unsupported_grant_type | 0.3 Token request - missing grant_type |
| TC-012 | Unsupported grant_type rejected with 400 | `POST /api/token` | Negative | Medium | grant_type=password | HTTP 400 | 0.4 Token request - unsupported grant type |
| TC-013 | Unsupported grant_type error code is unsupported_grant_type | `POST /api/token` | Negative | Medium | grant_type=password | error = unsupported_grant_type | 0.4 Token request - unsupported grant type |

## Search

The search endpoint: result shape, paging, best_match, encoding, and the required-parameter errors.

| ID | Case | Endpoint | Type | Priority | Test data | Expected result | Automated by |
| --- | --- | --- | --- | --- | --- | --- | --- |
| TC-014 | Track search returns 200 | `GET /search` | Positive | High | q=daft punk, type=track, limit=5 | HTTP 200 | 1.1 Search tracks by keyword |
| TC-015 | Track search returns a tracks page object | `GET /search` | Positive | High | q=daft punk, type=track | tracks object present with an items array | 1.1 Search tracks by keyword |
| TC-016 | Track search returns at least one result | `GET /search` | Positive | High | q=daft punk, type=track | tracks.items is not empty | 1.1 Search tracks by keyword |
| TC-017 | Search respects the limit parameter | `GET /search` | Boundary | High | limit=5 | tracks.items length <= 5 | 1.1 Search tracks by keyword |
| TC-018 | Each track result has the documented fields | `GET /search` | Positive | High | q=daft punk, type=track | id is 22 base62 characters, name non-empty, artists array non-empty, uri starts spotify:track: | 1.1 Search tracks by keyword |
| TC-019 | Search paging fields are consistent | `GET /search` | Positive | Medium | limit=5 | limit echoed as 5, offset 0, total is a number | 1.1 Search tracks by keyword |
| TC-020 | Album search returns albums | `GET /search` | Positive | High | q=random access memories, type=album, limit=5 | HTTP 200 and albums.items not empty | 1.2 Search albums by keyword |
| TC-021 | Album results use an allowed album_type | `GET /search` | Positive | Medium | q=random access memories, type=album | every album_type is album, single or compilation | 1.2 Search albums by keyword |
| TC-022 | Artist search returns artists | `GET /search` | Positive | High | q=daft punk, type=artist, limit=3 | HTTP 200, artists.items not empty, each has id, name and type=artist | 1.3 Search artists by keyword |
| TC-023 | Search accepts several types in one call | `GET /search` | Positive | Medium | type=track,album, limit=2 | response contains both a tracks and an albums object | 1.4 Search multiple types in one call |
| TC-024 | best_match=true adds a best_match object | `GET /search` | Positive | Medium | q=adele hello, type=track, best_match=true | best_match object present alongside tracks | 1.5 Search with best_match=true |
| TC-025 | best_match returns at most one item | `GET /search` | Boundary | Medium | best_match=true | best_match.items length <= 1 | 1.5 Search with best_match=true |
| TC-026 | Search honours offset | `GET /search` | Boundary | Medium | limit=1, offset=1 | HTTP 200, offset echoed as 1, items length <= 1 | 1.6 Search with offset (pagination) |
| TC-027 | Search handles special characters in q | `GET /search` | Positive | Medium | q=AC/DC, type=artist | HTTP 200 with a valid JSON body | 1.7 Search with special characters in query |
| TC-028 | Search without q is rejected | `GET /search` | Negative | High | type=track only | HTTP 400 with error.status 400 and a message | 1.8 Search - missing required q parameter |
| TC-029 | Search without type is rejected | `GET /search` | Negative | High | q=daft punk only | HTTP 400 with error.status 400 | 1.9 Search - missing required type parameter |
| TC-030 | Search with an invalid type value is rejected | `GET /search` | Negative | Medium | type=song | HTTP 400 with error.status 400 | 1.10 Search - invalid type value |

## Albums, tracks and artists

Catalogue reads by id, including the malformed-id versus not-found pair.

| ID | Case | Endpoint | Type | Priority | Test data | Expected result | Automated by |
| --- | --- | --- | --- | --- | --- | --- | --- |
| TC-031 | Get album returns 200 | `GET /albums/{id}` | Positive | High | album_id captured from album search | HTTP 200 | 2.1 Get album by id |
| TC-032 | Album response echoes the requested id | `GET /albums/{id}` | Positive | High | album_id captured from album search | response id equals the requested id | 2.1 Get album by id |
| TC-033 | Album type is an allowed value | `GET /albums/{id}` | Positive | Medium | album_id captured from album search | album_type is album, single or compilation | 2.1 Get album by id |
| TC-034 | Album reports at least one track | `GET /albums/{id}` | Positive | Medium | album_id captured from album search | total_tracks >= 1 | 2.1 Get album by id |
| TC-035 | Album embeds its track list | `GET /albums/{id}` | Positive | Medium | album_id captured from album search | tracks.items is a non-empty array of objects with id and track_number | 2.1 Get album by id |
| TC-036 | Album uri uses the spotify:album: scheme | `GET /albums/{id}` | Positive | Low | album_id captured from album search | uri starts with spotify:album: | 2.1 Get album by id |
| TC-037 | Album images carry url, width and height | `GET /albums/{id}` | Positive | Low | album_id captured from album search | each image object has a https url and numeric width/height | 2.1 Get album by id |
| TC-038 | Album tracks honours the limit parameter | `GET /albums/{id}/tracks` | Boundary | Medium | limit=10 | HTTP 200, items length <= 10 | 2.2 Get album tracks |
| TC-039 | Each album track has the documented fields | `GET /albums/{id}/tracks` | Positive | High | limit=10 | id, name, duration_ms > 0 and track_number present | 2.2 Get album tracks |
| TC-040 | Get track returns the requested track | `GET /tracks/{id}` | Positive | High | track_id captured from track search | HTTP 200, id echoes the request, type=track | 2.3 Get track by id |
| TC-041 | Track has a positive duration and a track uri | `GET /tracks/{id}` | Positive | Medium | track_id captured from track search | duration_ms > 0, uri starts spotify:track: | 2.3 Get track by id |
| TC-042 | Track embeds its album | `GET /tracks/{id}` | Positive | Medium | track_id captured from track search | album object with id and name | 2.3 Get track by id |
| TC-043 | Get several tracks returns both requested tracks | `GET /tracks?ids=` | Positive | Medium | two valid track ids | tracks array of length 2 with no null entries | 2.4 Get several tracks by ids |
| TC-044 | Get artist returns the requested artist | `GET /artists/{id}` | Positive | High | artist_id captured from artist search | HTTP 200, id echoes, name non-empty, type=artist, uri starts spotify:artist: | 2.5 Get artist by id |
| TC-045 | Artist albums honours limit and filters | `GET /artists/{id}/albums` | Boundary | Medium | limit=5, include_groups=album | HTTP 200, items length <= 5, each has id, name and album_type | 2.6 Get artist's albums |
| TC-046 | Album request with a malformed id is rejected | `GET /albums/{id}` | Negative | High | id=not-a-valid-id | HTTP 400 with error.status 400 | 2.7 Get album - malformed id |
| TC-047 | Album request for a non-existent id returns 404 | `GET /albums/{id}` | Negative | High | id=0000000000000000000000 (22 valid characters, no such album) | HTTP 404 with error.status 404 | 2.8 Get album - well-formed but non-existent id |

## Playlists

Playlist metadata, contents, cover art, and the not-found cases.

| ID | Case | Endpoint | Type | Priority | Test data | Expected result | Automated by |
| --- | --- | --- | --- | --- | --- | --- | --- |
| TC-048 | Get playlist returns 200 | `GET /playlists/{playlist_id}` | Positive | High | playlist_id of a public playlist | HTTP 200 | 3.1 Get playlist by id |
| TC-049 | Playlist response echoes id and has a name | `GET /playlists/{playlist_id}` | Positive | High | playlist_id of a public playlist | id equals the request, name is a non-empty string | 3.1 Get playlist by id |
| TC-050 | Playlist has an owner, type and snapshot | `GET /playlists/{playlist_id}` | Positive | Medium | playlist_id of a public playlist | owner.id present, type=playlist, snapshot_id is a string | 3.1 Get playlist by id |
| TC-051 | Playlist response includes an items page | `GET /playlists/{playlist_id}` | Positive | Medium | playlist_id of a public playlist | items object present with a numeric total | 3.1 Get playlist by id |
| TC-052 | Get playlist items returns 200 | `GET /playlists/{playlist_id}/items` | Positive | High | playlist_id of a public playlist | HTTP 200 | 3.2 Get playlist items |
| TC-053 | Playlist entries carry added_at and the track object | `GET /playlists/{playlist_id}/items` | Positive | High | playlist_id of a public playlist | added_at is ISO 8601, each entry has an item/track object with a name | 3.2 Get playlist items |
| TC-054 | Playlist items paging fields are typed correctly | `GET /playlists/{playlist_id}/items` | Positive | Medium | limit=5 | limit, offset and total are numbers, next is string or null | 3.2 Get playlist items |
| TC-055 | fields filter narrows the playlist items response | `GET /playlists/{playlist_id}/items` | Positive | Medium | fields=items(added_at),total,limit | response keeps total and limit and each entry keeps added_at | 3.3 Get playlist items with fields filter |
| TC-056 | Playlist cover image endpoint returns an array | `GET /playlists/{playlist_id}/images` | Positive | Low | playlist_id of a public playlist | HTTP 200 and the body is an array | 3.4 Get playlist cover image |
| TC-057 | Playlist request with a malformed id is rejected | `GET /playlists/{playlist_id}` | Negative | High | playlist_id=not-a-valid-id | HTTP 400 | 3.5 Get playlist - malformed id |
| TC-058 | Playlist request for a non-existent id returns 404 | `GET /playlists/{playlist_id}` | Negative | High | playlist_id=0000000000000000000000 | HTTP 404 | 3.6 Get playlist - non-existent id |

## Auth and token handling on the Web API

Missing, invalid, empty and expired tokens, plus a wrong auth scheme.

| ID | Case | Endpoint | Type | Priority | Test data | Expected result | Automated by |
| --- | --- | --- | --- | --- | --- | --- | --- |
| TC-059 | Request without a token returns 401 | `GET /search` | Negative | High | No Authorization header | HTTP 401 | 4.1 Request without Authorization header |
| TC-060 | Unauthenticated error body follows the documented shape | `GET /search` | Negative | High | No Authorization header | error.status = 401 and error.message is a non-empty string | 4.1 Request without Authorization header |
| TC-061 | Missing token is reported in WWW-Authenticate | `GET /search` | Negative | Medium | No Authorization header | WWW-Authenticate header contains error="missing_token" | 4.1 Request without Authorization header |
| TC-062 | Invalid token returns 401 | `GET /albums/{id}` | Negative | High | Bearer invalidtoken123 | HTTP 401 | 4.2 Request with invalid access token |
| TC-063 | Invalid token is reported in WWW-Authenticate | `GET /albums/{id}` | Negative | Medium | Bearer invalidtoken123 | WWW-Authenticate header contains error="invalid_token" | 4.2 Request with invalid access token |
| TC-064 | Empty bearer value is treated as invalid | `GET /search` | Negative | Medium | Authorization: Bearer (empty) | HTTP 401 with error="invalid_token" in WWW-Authenticate | 4.3 Request with empty bearer token |
| TC-065 | Basic auth scheme is rejected on the Web API | `GET /search` | Negative | Medium | Authorization: Basic Zm9vOmJhcg== | HTTP 401 | 4.4 Request with wrong auth scheme (Basic) |
| TC-066 | Expired token returns 401 | `GET /search` | Negative | High | A token captured more than 60 minutes ago, pasted into expired_token | HTTP 401 | 4.5 Request with expired access token (manual setup) |
| TC-067 | Token endpoint rejects the GET method | `GET /api/token` | Negative | Low | GET with grant_type=client_credentials | HTTP 405 | 4.6 Token endpoint called with GET |

## Response contract and headers

Headers, paging fields, and fields Spotify changed during 2026.

| ID | Case | Endpoint | Type | Priority | Test data | Expected result | Automated by |
| --- | --- | --- | --- | --- | --- | --- | --- |
| TC-068 | Search response is served as JSON | `GET /search` | Positive | Medium | q=daft punk, type=track | Content-Type contains application/json | 5.1 Response headers on search |
| TC-069 | Album response is cacheable | `GET /albums/{id}` | Observation | Low | album_id captured from album search | Log whether ETag and Cache-Control are returned | 5.2 ETag and Cache-Control on album |
| TC-070 | Conditional album request still returns 200 without If-None-Match | `GET /albums/{id}` | Positive | Low | No If-None-Match header | HTTP 200 | 5.2 ETag and Cache-Control on album |
| TC-071 | Album tracks paging object is complete | `GET /albums/{id}/tracks` | Positive | Medium | limit=5 | href, limit, offset, total present and typed; next/previous are string or null | 5.3 Pagination contract on album tracks |
| TC-072 | Artist object field set matches the current contract | `GET /artists/{id}` | Observation | Medium | artist_id captured from artist search | Log whether followers and popularity are present | 5.4 Artist object - deprecated fields probe |
| TC-073 | Removed playlist tracks endpoint no longer serves data | `GET /playlists/{id}/tracks` | Observation | Medium | playlist_id of a public playlist | Log the status; the documented replacement is /items | 5.5 Removed endpoint probe - /playlists/{id}/tracks |

## Exploratory boundary probes

Cases where the documentation does not settle the expected result, so the run records what happens.

| ID | Case | Endpoint | Type | Priority | Test data | Expected result | Automated by |
| --- | --- | --- | --- | --- | --- | --- | --- |
| TC-074 | Search limit above the documented maximum | `GET /search` | Boundary | Medium | limit=50 (documented maximum is 10) | Record whether the API rejects the value or clamps it | 6.1 Probe - search limit above documented max |
| TC-075 | Album tracks with limit=0 | `GET /albums/{id}/tracks` | Boundary | Low | limit=0 | Record the status and the effective limit | 6.2 Probe - album tracks limit=0 |
| TC-076 | Search query longer than the documented maximum | `GET /search` | Boundary | Low | q of 251 characters (documented maximum 250) | Record whether the API rejects the query | 6.3 Probe - search query over max length |
| TC-077 | Search accepts a non-Latin query | `GET /search` | Positive | Medium | q=عمرو دياب, type=artist | HTTP 200 with a valid artists page | 6.4 Probe - unicode search query |
| TC-078 | App-only token cannot read user data | `GET /me` | Negative | Medium | Client credentials token | Record the status; the documented outcome is a rejection, not a profile | 6.5 Probe - /me with app-only token |

## Manual checks

Checks that need a burst of traffic, a real clock wait, or a conditional request.

| ID | Case | Endpoint | Type | Priority | Test data | Expected result | Automated by |
| --- | --- | --- | --- | --- | --- | --- | --- |
| TC-079 | Rate limit returns 429 with Retry-After | `Any GET` | Negative | Medium | Burst of requests in a short window | HTTP 429, Retry-After header present, no reason field | Manual |
| TC-080 | Quota exhaustion is distinguishable from a rate limit | `Any GET` | Negative | Low | Requests beyond the account quota | HTTP 429 with error.reason = QUOTA_EXCEEDED and Retry-After | Manual |
| TC-081 | Token stops working after one hour | `Any GET` | Negative | High | A token obtained 60+ minutes earlier | HTTP 401 until a new token is requested | Manual |
| TC-082 | Conditional request returns 304 when the ETag matches | `GET /playlists/{id}` | Positive | Low | If-None-Match with the ETag from a previous 200 | HTTP 304 with an empty body | Manual |
| TC-083 | Two catalogue reads return the same data | `GET /albums/{id}` | Positive | Low | The same album id requested twice in a row | Same id, name and total_tracks both times (no write path) | Manual |

## Not covered by this suite

These need a different OAuth flow or a higher access tier, so they are out of scope on purpose:

- Everything under `/me` except the probe in TC-078: saved tracks, playlists, playback state and player control all need a user token from the Authorization Code flow.
- Write operations: creating a playlist, adding items, following artists.
- Anything in the Business tier: public integrations, higher quotas, endpoint-specific rate limits.
