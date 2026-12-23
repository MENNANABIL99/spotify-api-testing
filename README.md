# Spotify Web API - API testing portfolio

A Postman test suite for the Spotify Web API, built as a portfolio piece for API testing work.

It covers the token flow, five resource areas, the error families a client actually hits (400, 401, 404, 405),
the paging contract, and a set of boundary probes where the documentation does not settle the answer. Every
check carries a test case ID, and every ID is written down in [`docs/test-cases.md`](docs/test-cases.md), so a
failed test points back at a written case instead of at a cryptic assertion.

**What is in the box**

| | |
| --- | --- |
| Requests in the collection | 44, in 7 folders |
| Automated assertions | 78 |
| Written test cases | 83 (78 automated, 5 manual) |
| Observations written up | 10 in [`docs/defect-report.md`](docs/defect-report.md) |
| Checks you can run with no account at all | 21, in `scripts/no-credentials-checks.sh` |

## What it demonstrates

- **OAuth 2.0 Client Credentials flow** implemented and tested, including four ways it can fail.
- **Chained requests**: the search requests capture real album, track and artist ids into collection variables,
  and the later requests use them. Run the collection in order and no id is ever hard-coded.
- **Negative testing with a purpose**: a malformed id must give 400, a well-formed id for something that does not
  exist must give 404. The suite proves the API keeps those two apart.
- **Contract testing**: paging fields, required fields, uri formats, and the fields Spotify changed during 2026.
- **Honest reporting**: [`docs/defect-report.md`](docs/defect-report.md) separates what was reproduced on the live
  API from what is documented behaviour, and says which checks are still open.

## What's in this repo

```
spotify-api-testing/
├── postman/
│   ├── Spotify-API-Testing.postman_collection.json      # the suite
│   └── Spotify-API-Testing.postman_environment.json     # placeholders only, no secrets
├── docs/
│   ├── test-cases.md                                    # the written cases, 83 of them
│   ├── test-cases.csv                                   # the same table for a spreadsheet or a test tool
│   └── defect-report.md                                 # observations, evidence, open questions
├── scripts/
│   └── no-credentials-checks.sh                         # 21 checks you can run with no account at all
├── tests/
│   ├── package.json                                     # Newman runner
│   └── run-tests.sh                                     # one command, HTML report out
└── .github/workflows/api-tests.yml                      # optional CI, manual trigger only
```

## Before you start: what you need

1. **A Spotify account with Premium.** Since February 2026 Spotify only lets a Premium account create a
   developer app, and each developer gets one Client ID on the Personal tier
   ([access tiers](https://developer.spotify.com/personal/documentation/web-api/concepts/access-tiers)).
   This is Spotify's rule, not this project's.
2. **Postman** (desktop or web) to run the collection by hand, or **Node 18+** for the command-line runner.

If you do not have Premium you can still read the suite, run `scripts/no-credentials-checks.sh` with no account
at all, and use the test cases as a design exercise. The catalogue folders are the only part that needs the token.

## Setup, about 10 minutes

### Step 1 - create the app and get your credentials

1. Sign in at <https://developer.spotify.com/dashboard> with the Premium account.
2. **Create app**. Any name and description, for example `API Testing Portfolio`.
3. **Redirect URI**: the form requires one, so enter `http://localhost:8888/callback`. This project never uses
   the redirect, because the Client Credentials flow has no user login. Leave "Which API/SDKs are you planning
   to use" on Web API.
4. Save, then open **Settings**. Copy the **Client ID**, then **View client secret** and copy that too.

Treat the secret like a password. It stays in your Postman environment, and nowhere else.

### Step 2 - import

In Postman: **Import** → choose both files from `postman/`. Then pick
`Spotify API - Personal (fill in your own values)` in the environment selector, top right.

### Step 3 - fill in the environment

Open the environment and replace the placeholders:

| Variable | What to put there |
| --- | --- |
| `client_id` | your Client ID |
| `client_secret` | your Client Secret |
| `playlist_id` | a public playlist you created (step 5) |
| `expired_token` | leave empty, it is only for the expired-token check |

### Step 4 - get a token, then run the collection

1. Open request **0.1 Get access token (client credentials)** and hit **Send**. A 200 with an `access_token` in the
   body means your credentials work. The request stores the token in a collection variable.
2. Open the collection, click **Run**, and run all folders in order. Order matters: 0.1 stores the token and the
   search requests store the ids the later requests use.

### Step 5 - point the playlist requests at a playlist you own

Spotify-owned editorial playlists behave differently by design: the metadata comes back without contents, and
the contents endpoint answers 404 (see OBS-07 in the defect report). So the playlist folder needs a playlist of
yours:

1. In the Spotify app, create a playlist with three or four songs.
2. Check it is public: open the playlist, **Edit details**, and make sure the public option is on.
3. **Share → Copy link to playlist**. The link looks like `https://open.spotify.com/playlist/<id>?si=...`. The
   id is the part between `/playlist/` and `?`.
4. Paste that id into `playlist_id` in the environment.

Until you do this, the three playlist checks fail with a message telling you exactly this. That is deliberate: a
failing test that explains itself is better than a passing test that silently checks nothing.

### Step 6 (optional) - the expired-token check

Access tokens last one hour and the Client Credentials flow has no refresh token. To run **TC-066**:

1. Run 0.1 and copy the token from the response body.
2. Come back more than an hour later, paste it into `expired_token`, and run request **4.5**.

Until then that request logs a note and skips its assertion.

## What you should see on a correct run

- **Folders 0 to 4**: these are the strict checks, and on a correct setup all of them should pass. If one fails,
  the failure message says what to look at first (credentials, a missing id, or an expired token).
- **Folder 5 and 6**: these are probes. Their checks pass as long as the API stayed inside the documented
  contract, and the console prints what actually came back: whether `followers` is still in the artist object,
  what status the removed `/playlists/{id}/tracks` path returns, what `limit=50` does now, whether `/me` answers
  401 or 403 to an app token. Read the console output after the run and write the answers into
  `docs/defect-report.md`, section 3.
- **TC-066** is skipped until you paste an expired token, and the playlist checks fail until you set `playlist_id`.

One caveat worth stating plainly: the search requests run against the live catalogue, so a test can fail because
the catalogue changed rather than because the API broke. If a name assertion fails, look at what came back before
you call it a defect.

## What was verified, and what wasn't

A portfolio piece is only worth something if its claims hold up, so this is stated plainly.

**Verified against the live API, with no credentials:** the token endpoint's behaviour with bad input, and the 401
family on the Web API. That is the 21 checks in `scripts/no-credentials-checks.sh`, plus the same assertions inside
the collection (requests 0.2 to 0.4 and all of folder 4). All of them pass today.

**Not executed yet, because they need a Client ID and Secret:** everything in folders 1 to 3 (search, albums,
tracks, artists, playlists). Those assertions are written against Spotify's Personal-tier reference as published
in December 2026, and each one checks a field the reference marks as required. The first real execution happens
when you run them with your own credentials, and the answers belong in `docs/defect-report.md`, section 3.

So if a check in folders 1 to 3 fails on your first run, read the body before calling it a defect: it is either
your environment (empty `playlist_id`, expired token) or a change in the live catalogue.

## Running from the command line

```bash
cd tests
npm install
export CLIENT_ID="your client id"
export CLIENT_SECRET="your client secret"
export PLAYLIST_ID="your public playlist id"
./run-tests.sh
```

The runner passes the credentials as environment overrides, so nothing secret is written to a file, and it writes
`tests/reports/report.html`, which is the artifact to screenshot for a portfolio or a CV attachment.

## Keeping the secret out of git

- The environment file in this repo contains placeholders only. Fill it in inside Postman, and if you export it
  again, keep the export out of the repository.
- `.gitignore` already ignores `*.local.json`, `.env`, `tests/reports/` and `node_modules/`.
- If a secret ever does reach a commit, rotate it in the dashboard straight away: a secret in git history stays
  readable even after a new commit.

## Reading a failure

| What you see | What it usually means |
| --- | --- |
| `400 invalid_client` on 0.1 | `client_id` or `client_secret` is wrong, or has a trailing space from the copy |
| `401` on everything after 0.1 | the token expired (one hour) or the collection variable was cleared: re-run 0.1 |
| `403` on a request | the endpoint needs a user token or a higher tier; it is out of scope for this suite |
| `404` on the playlist folder | `playlist_id` is empty, or points at an editorial playlist |
| `429` | rate limit or quota. Check `Retry-After`, and check `error.reason` to tell the two apart |
| a name or count assertion fails | the live catalogue changed; look at the body before treating it as a defect |

## Using this on a CV or in an interview

A short, accurate way to describe it:

> Built an API test suite for the Spotify Web API in Postman: 44 requests and 78 automated assertions covering
> OAuth client-credentials authentication, search, album, track, artist and playlist endpoints, negative and
> boundary cases, and the paging contract. Wrote 83 test cases and a defect report with 10 documented
> observations, including four reproduced live.

Things worth having ready to say out loud:

- **Why Client Credentials and not the Authorization Code flow**: the suite tests public catalogue data, so no
  user needs to log in, and a secret that stays on the server is acceptable for a read-only test client. If the
  suite needed a user's saved tracks, that choice would be wrong.
- **How the requests stay independent of hard-coded data**: the search requests store real ids in collection
  variables, so the album, track and artist requests test whatever the catalogue returned today. The alternative,
  hard-coding ids, makes a suite that rots silently.
- **Why 400 and 404 are tested as a pair**: telling "your id is malformed" apart from "your id is fine but there
  is nothing there" is the difference between a client bug and a user-facing empty state.
- **The most interesting finding**: the 401 body is identical whether the token was missing, empty or invalid;
  only the `WWW-Authenticate` header distinguishes them, so a client that reads the JSON picks the wrong recovery.
  That is OBS-01, and it is the kind of thing that only shows up when you test the negative cases on purpose.

## Sources

Written against Spotify's Personal-tier reference and changelog as published on 24 December 2026. The full list
of pages is at the bottom of [`docs/defect-report.md`](docs/defect-report.md).
