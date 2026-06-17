# CF Summit 2026 schedule data

Tooling that scrapes the **Adobe ColdFusion Summit 2026** agenda into a static,
diff-friendly `data.json`. This is a personal scribble project (Ben Nadel). The
build tooling lives in `compile/`; the generated output is written to the
sibling `app/` directory, which is what the downstream app consumes.

## How it works

`build.py` is the single entry point. Run it repeatedly:

```
python3 build.py              # download fresh payloads, back up, rebuild, diff
python3 build.py --no-download # rebuild from existing inputs/ (offline)
```

Pipeline, in order:
1. **Download** five JSON payloads from the Attendease API (`curl`) into
   `compile/inputs/`. Each is staged to a temp dir and validated as non-empty
   JSON first; `inputs/` is only updated if **all five** succeed (no partial
   writes).
2. **Back up** the existing `app/data.json` → `app/data.json.backup` (so a
   corrupt or empty upstream payload can never clobber the last known-good
   output).
3. **Rebuild** `app/data.json` from the payloads.
4. **Compare** the new `app/data.json` against `app/data.json.backup` and print a
   summary of added / removed / changed sessions (with the changed field names)
   and sponsor changes. Identical → "No changes".

### The five API endpoints (source: https://cfsummit.adobeevents.com/agenda/)

| Local file in `inputs/` | API endpoint |
|---|---|
| `sessions.json`    | `/api/sessions.json?meta=true&ignore_session_restrictions=false&include_media_options=true` |
| `presenters.json`  | `/api/presenters.json?meta=true&sort=undefined&use_weight=f` |
| `rooms.json`       | `/api/rooms.json?meta=true` |
| `venues.json`      | `/api/venues.json?meta=true` |
| `sponsors.json`    | `/api/sponsors.json?meta=true` |

- These return HTTP 200 with **no authentication**. The live `sessions` URL on
  the site carries a personal `attendee_member_token` — it is **not required**
  and is deliberately omitted from `build.py` so no credential is committed.
- Endpoint names are authoritative; `inputs/` filenames match them.

## data.json structure

```
{
  conference, venue, sourceUrl, source,
  days: [ { day, date, sessions: [ {
    code, title, description, track, topic, venue,
    date, startTime, endTime, durationMinutes, timezone,
    speakers: [ { id, name, company, title, bio, photoUrl, social? } ],
    sponsors: [ { id, name } ]   // usually empty; from sponsor_ids
  } ] } ],
  sponsors: [ { name, level, url, description, logoUrl } ]  // top-level, all sponsors
}
```

- **Two days:** June 22 (20 sessions) and June 23 (21 sessions). Counts include
  plenary items (Breakfast, Break, Lunch, Party, keynotes).
- **`track`** = the breakout-room grouping from `rooms.json`: `AI`, `CF Core`,
  `CF Ecosystem`, or `General Room` (plenary).
- **`topic`** = a topic tag derived from the session's `filters` id (mapped in
  `build.py` `topic_label`): `ColdFusion Core`, `AI in Web Development`,
  `ColdFusion Ecosystem`, or `null` for plenary items. Topic ≈ track but not 1:1
  — e.g. code 105 sits in the CF Core room but is topic-tagged AI in Web
  Development. The 3 filter ids are stable; only re-check if Adobe renames tracks.
- **`venue`** = physical room name from `venues.json` keyed by the instance's
  `venue_id`: `Monet 4`, `Bellagio Ball room 1`, `Bellagio Ball room 3&4`, or
  `3600 S Las Vegas Blvd` (the plenary General Room / building address).
- **`code`** is the session's stable id. Sessions are keyed for diffing by
  `(code, date, startTime)` so multi-instance items (Lunch/Breakfast/Break,
  which run on both days) are tracked correctly.

## Design rules (important — keep these invariants)

- **Static output only.** `data.json` is built from an explicit field whitelist.
  Volatile API fields are intentionally **excluded** (`attendance`,
  `last_updated`, `has_started`/`has_ended`, `meta`) so that a diff against the
  backup reflects only real content changes, never live churn. If you add a
  field, make sure it's stable; never pipe through a counter or timestamp.
- **Deterministic ordering** everywhere (days by date, sessions by
  start-time+track, sponsors by level then name) so textual diffs are clean.
- **`inputs/` is the source of truth; `data.json` is generated.** Manual edits
  to `app/data.json` do NOT survive a rebuild (confirmed expected behavior). A
  rebuild reverts them and the diff will report the reversion. If a persistent
  override is ever needed (e.g. a hand-fixed title), add an override map in
  `build.py` keyed by session `code` — do not edit `data.json` directly.
- `build.py` reads payloads from `compile/inputs/` (or, when run from inside
  `inputs/`, alongside the script) and always writes output to the sibling
  `app/` directory. Input path auto-detects; the output path is fixed at
  `../app/` relative to the script. There should be only ONE copy of the script
  (here).

## Files

- `build.py` — the only script. Download + backup + rebuild + diff.
- `../app/data.json` — generated output (the deliverable); written to the
  sibling `app/` directory.
- `../app/data.json.backup` — previous run's output; transient local artifact.
  Consider gitignoring it.
- `inputs/` — the five downloaded API payloads (regenerated by `build.py`).
