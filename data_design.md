# Arrowknot — Data & Multiplayer Design

> Companion to `lld.md` (which covers *flows*) and `plan.md` §4 (which covers the *initial* Firebase schema). This document defines the **concrete data model** for the user profile, ranked 1v1, friend rooms, solo progression, daily puzzle, and leaderboard — after the product decisions locked on 2026-05-24.
>
> Where this document conflicts with `plan.md` §4, **this document wins** (those sections are explicitly marked superseded below).

---

## 0. Decisions locked (2026-05-24)

| Question | Decision | Implication |
|---|---|---|
| 1v1 puzzle | **Same board for both players, 90-second time limit** | Match has a server-authoritative deadline; tiebreak is arrows-cleared then time |
| Match format | **Best of 1** | Single board → single ELO update. No round state. |
| Friends list | **None** | Rooms = share a 6-char code. No `friends[]` field, no friend graph, no friends-only LB |
| Leaderboard | **Global all-time ELO only** | One ranking. No weekly, no country, no friends scope. |

### Superseded from `plan.md` §4

- `users/{uid}.friends: string[]` → **removed** (no friends list)
- `users/{uid}.equipped`, `users/{uid}.ownedCosmetics` → **removed** (no shop)
- `cosmetics/{cosmeticId}` collection → **deleted entirely**
- `levels/{levelId}` collection → **deleted entirely** (puzzles are generated client-side from a deterministic seed via `PuzzleGenerator`; there is no static level definition to fetch)
- Apple sign-in references in `lld.md` §9 → ignore (Google-only per project memory)
- `users/{uid}.bestSoloTimeSec` → **removed** from root; derive from `levelProgress` subcollection if ever needed
- `users/{uid}.soloLevelsCompleted` / `highestTierCleared` → **removed** from root (decided 2026-05-24); derived in code from the `levelProgress` subcollection. Cuts a write-rule loosening and a CF that would otherwise be needed to maintain rollups.

---

## 1. Identity vs. profile (two entities, not one)

We keep auth identity and game profile **separate** on purpose. `AppUser` already exists in [lib/features/auth/domain/entities/app_user.dart](lib/features/auth/domain/entities/app_user.dart) — it holds only what Firebase Auth gives us (uid, email, displayName, photoUrl).

`UserProfile` is the **game-side** identity. It lives in Firestore at `users/{uid}` and is loaded after sign-in.

```
┌──────────────────────────┐         ┌────────────────────────────┐
│   AppUser                │         │   UserProfile              │
│   (from Firebase Auth)   │ 1 ─── 1 │   (from Firestore users/)  │
│   uid, email, photoUrl   │         │   coins, ELO, XP, stats    │
└──────────────────────────┘         └────────────────────────────┘
        identity                              game state
```

This split matters because:
- Sign-in can succeed before the Firestore profile loads — UI can render greeting from `AppUser` while `UserProfile` is fetching.
- Profile changes (coins/ELO) shouldn't cause auth-state recomputes.
- Account deletion only needs to scrub `UserProfile`; Firebase Auth handles the identity side.

---

## 2. `users/{uid}` — UserProfile schema (canonical)

```typescript
users/{uid}: {
  // ─── Identity mirror (denormalized from Auth for queries) ────────
  uid:                string,         // == document id
  displayName:        string,         // mirrored from Google account; user can edit
  photoUrl:           string | null,  // Google avatar URL
  createdAt:          timestamp,
  lastSeenAt:         timestamp,      // updated on each app foreground

  // ─── Account progression ──────────────────────────────────────────
  coins:              number,         // earned only; no spending sink in v1
  xp:                 number,         // cumulative, never decreases
  level:              number,         // derived from xp via curve in §7

  // ─── Ranked stats ─────────────────────────────────────────────────
  elo:                number,         // ranked 1v1 rating, default 1200
  rankedWins:         number,
  rankedLosses:       number,
  rankedDraws:        number,         // both finish or both fail-to-finish with equal score
  rankedGamesPlayed:  number,         // == wins + losses + draws; denormalized for LB gate

  // ─── Solo progression ─────────────────────────────────────────────
  // Per-level results live in users/{uid}/levelProgress/{levelId}.
  // No root-level rollup fields — counts/tier-cleared are derived in
  // code from the subcollection (one snapshot subscription, cached by
  // the Firestore SDK).

  // ─── Streak ───────────────────────────────────────────────────────
  currentStreak:       number,        // consecutive days played
  lastStreakDay:       string,        // 'YYYY-MM-DD' in user's local TZ at the time of play
  longestStreak:       number,

  // ─── Push ─────────────────────────────────────────────────────────
  fcmToken:            string | null, // current device's FCM token (overwritten on re-register)

  // ─── Anti-abuse ───────────────────────────────────────────────────
  bannedUntil:         timestamp | null, // null when active. Set by CF on cheat detection.
}
```

### Why no `email`?

Email is in the Firebase Auth user record (`AppUser.email`); duplicating it in Firestore opens it up to any signed-in user who can read `users/*` for the leaderboard. We keep PII off the public-readable doc.

### Why these fields are denormalized

- `level` is derived from `xp` but stored to avoid recomputing on every read — bumped by the same CF that increments `xp`.
- `rankedGamesPlayed` is a sum but stored so the leaderboard query can `where('rankedGamesPlayed', '>=', 10)` without a count.

### Subcollections

```
users/{uid}/levelProgress/{levelId}     // §5
users/{uid}/dailyEarnings/{YYYY-MM-DD}  // §7 — daily-cap tracking
users/{uid}/dailyResults/{YYYY-MM-DD}   // §6 — daily-puzzle results (when shipped)
```

---

## 3. Ranked 1v1 — full data model

Locked rules: **same board, 90-second limit, best of 1, winner = most arrows cleared (tiebreak: earlier finishTime; secondary tiebreak: draw).**

### 3.1 `rankedQueue/{uid}` — matchmaking queue

```typescript
rankedQueue/{uid}: {
  uid:           string,        // == doc id
  displayName:   string,        // denormalized so the CF doesn't fan-read users/*
  photoUrl:      string | null,
  elo:           number,        // snapshot at enqueue
  enqueuedAt:    timestamp,     // serverTimestamp
}
```

- One doc per queued user. Doc is **deleted** by the CF when a match is found, or by `cleanupRankedQueue` after 60s, or by the client on cancel.
- ELO band widening (per `lld.md` §6): ±100 → ±200 @ 5s → ±400 @ 10s → "any" @ 20s.

### 3.2 `rankedMatches/{matchId}` — match doc

`matchId` is a CF-generated random ID (Firestore auto-id).

```typescript
rankedMatches/{matchId}: {
  // ─── Participants (snapshots at match creation) ──────────────────
  player1Id:        string,
  player2Id:        string,
  player1Name:      string,        // denormalized for results screen
  player2Name:      string,
  player1PhotoUrl:  string | null,
  player2PhotoUrl:  string | null,
  player1Elo:       number,        // snapshot used in ELO math
  player2Elo:       number,

  // ─── Board ───────────────────────────────────────────────────────
  puzzleSeed:       string,        // 'ranked_{matchId}' — deterministic for both clients
  arrowCount:       number,        // total arrows in starting board (for cleared/total UI)
  difficultyTier:   string,        // 'medium' for v1; later: based on avg ELO of pair

  // ─── Timing (server-authoritative) ───────────────────────────────
  createdAt:        timestamp,
  startedAt:        timestamp,     // == createdAt + 3s countdown buffer
  deadlineAt:       timestamp,     // == startedAt + 90s. Authoritative end of race.
  finishedAt:       timestamp | null,

  // ─── Per-player progress (written by clients via callable CF) ────
  player1Result:    PlayerResult | null,
  player2Result:    PlayerResult | null,

  // ─── Outcome (written by CF when resolved) ───────────────────────
  state:            'racing' | 'resolving' | 'finished',
  outcome:          'p1_win' | 'p2_win' | 'draw' | 'both_forfeit' | null,
  winnerId:         string | null,
  resolution:       'cleared' | 'time_up' | 'forfeit' | null,
  eloChange:        { p1: number, p2: number } | null,
}

PlayerResult: {
  arrowsCleared:   number,        // 0..arrowCount
  livesUsed:       number,        // 0..3
  finishTimeMs:    number | null, // ms since startedAt when board was cleared; null if didn't clear
  forfeited:       boolean,       // true on disconnect-past-grace
  submittedAt:     timestamp,     // when the client called submitRankedResult
}
```

### 3.3 Resolution algorithm

Run by `submitRankedResult` CF (transactional). Triggered when either:
- both players have submitted a `PlayerResult`, OR
- the scheduled `concludeRankedMatch` fires at `deadlineAt + 10s` (10s grace for late submission), OR
- one player submits a forfeit (instant resolution, opponent wins).

```
1. Read match doc. If state != 'racing', return (idempotent).
2. Read both player results. Treat missing/forfeited as
     { arrowsCleared: 0, finishTimeMs: null, forfeited: true }.
3. Determine outcome:
     if p1.forfeited && p2.forfeited:        outcome = 'both_forfeit', resolution = 'forfeit'
     else if p1.forfeited:                   outcome = 'p2_win',       resolution = 'forfeit'
     else if p2.forfeited:                   outcome = 'p1_win',       resolution = 'forfeit'
     else:
       // Compare cleared first.
       if p1.cleared > p2.cleared:           outcome = 'p1_win'
       elif p2.cleared > p1.cleared:         outcome = 'p2_win'
       else:
         // Tied on cleared. Whoever cleared the *whole* board first wins.
         if p1.finishTimeMs != null && p2.finishTimeMs != null:
           outcome = (p1.finishTimeMs < p2.finishTimeMs) ? 'p1_win' : 'p2_win'
         elif p1.finishTimeMs != null:        outcome = 'p1_win'
         elif p2.finishTimeMs != null:        outcome = 'p2_win'
         else:                                outcome = 'draw'    // neither cleared, same count
       resolution = (p1.finishTimeMs != null || p2.finishTimeMs != null) ? 'cleared' : 'time_up'
4. Compute ELO delta using player1Elo/player2Elo snapshots (formula in §8).
5. Atomically:
     - update match: state='finished', outcome, winnerId, resolution, eloChange, finishedAt
     - update both users/{uid}: elo, rankedWins/Losses/Draws, rankedGamesPlayed, coins, xp
6. Return outcome to caller.
```

### 3.4 Time synchronization

The 90-second clock **must** be the same on both devices. Approach:

- CF sets `startedAt` and `deadlineAt` using server time when creating the match.
- Clients read these timestamps and compute remaining time as `deadlineAt.toMillis() - DateTime.now().millisecondsSinceEpoch`.
- Local clock skew is bounded by the user's NTP. We don't attempt sub-second sync — 90s ± 2s skew is acceptable for a casual game.
- **3-second countdown buffer**: `startedAt = createdAt + 3s`. Gives both clients time to navigate, load the board, and show a "3, 2, 1, GO" overlay before the timer actually starts ticking.
- Server time is taken from `FieldValue.serverTimestamp()` so we never trust client-provided timestamps for fairness.

### 3.5 Disconnect & reconnect

Per `lld.md` §12: 10-second grace via RTDB presence (`.info/connected`).

| Scenario | Behavior |
|---|---|
| Client backgrounds app | RTDB presence drops within ~5s → grace starts |
| Reconnects within 10s | Resume race; remaining time = `deadlineAt - now` |
| Doesn't reconnect | CF marks player as `forfeited: true`, resolves match (opponent wins by forfeit) |
| Both forfeit | Outcome `both_forfeit`; no ELO change, no rewards |
| App killed and reopened mid-match | Router redirect: read `liveRanked/{matchId}` (it's in localStorage too — see §10), navigate to ranked game screen with remaining time |

The grace window is implemented by a scheduled CF (`concludeRankedMatch`) set to fire at `deadlineAt + 10s`. If it fires and the match is still `racing`, it runs the resolution with whatever results are in the doc.

### 3.6 RTDB live tree (revised from `plan.md` §4.2)

```
liveRanked/{matchId}/{uid}:
  arrowsCleared:   number          // mirrors PlayerResult.arrowsCleared
  livesLeft:       number
  lastUpdate:      serverTimestamp
  presence:        { online: boolean, lastSeen: serverTimestamp }
```

Writes happen on every arrow tap (debounced to ~5/sec max). Opponent's RTDB node powers the "opponent: 7/12 cleared" pill on the race screen.

**Note**: progress as a 0.0–1.0 float is dropped in favor of integer `arrowsCleared` — same information, and the resolution CF needs the integer count anyway. UI computes the fraction.

---

## 4. Friend rooms — schema (mostly retained, minor changes)

`plan.md` §4.1 `rooms/{roomCode}` schema stays, with:

- **`avatarColor`** stays (rooms don't show photos to avoid cross-user PII surface; we deterministically color from uid hash).
- **No best-of-N** state — rooms are always single-board single-result (same as before).
- **Add `puzzleSeed` derivation**: `room_{roomCode}_${roundNumber}`. `roundNumber` increments when host taps "play again" so re-runs get a new board without re-creating the room.

```typescript
rooms/{roomCode}: {
  hostId:          string,
  state:           'lobby' | 'racing' | 'finished',
  createdAt:       timestamp,
  startedAt:       timestamp | null,
  finishedAt:      timestamp | null,
  ttlAt:           timestamp,         // createdAt + 24h
  roundNumber:     number,            // starts at 1, ++ on "play again"
  puzzleSeed:      string,            // 'room_{roomCode}_{roundNumber}'
  difficultyTier:  string,            // host-chosen tier name
  maxPlayers:      number,            // capped at 10
  players: {
    {uid}: {
      displayName:    string,
      avatarColor:    string,         // deterministic from uid; no photo URL leaked
      joinedAt:       timestamp,
      isReady:        boolean,
      arrowsCleared:  number,         // server-side rollup written by submitRoomResult
      finishTimeMs:   number | null,
      finalRank:      number | null,  // set by CF on state→finished
      forfeited:      boolean,
    }
  }
}
```

Live per-tap writes still go to `liveRooms/{roomCode}/{uid}/{arrowsCleared, livesLeft, lastUpdate, presence}` in RTDB (same shape as ranked).

---

## 5. Solo progression — schema & tier-unlock derivation

**Storage decision (2026-05-24)**: solo progress is written **directly by the client** to Firestore — no Cloud Function in the loop. Field-shape constraints live in the security rules. Rationale:

- Solo progress doesn't feed the leaderboard (which is pure ranked ELO), so a malicious client inflating their own stats is a self-inflicted vanity hit, not a competitive cheat.
- Firestore SDK's offline persistence handles in-flight writes when the user clears a level on the subway — they queue and sync on reconnect. A callable CF would just fail offline.
- No CF = no cold-start latency for the most common write in the app.

```typescript
users/{uid}/levelProgress/{levelId}: {
  levelId:        number,           // 1..200
  tier:           string,           // 'tutorial' | 'easy' | ... | 'master' (denormalized for queries)
  firstClearedAt: timestamp,
  lastPlayedAt:   timestamp,
  attempts:       number,
  bestTimeMs:     number,
  bestLivesLeft:  number,           // 0..3 — higher is better
  stars:          number,           // 0..3 — derived; see §5.2
}
```

Rules constrain creates to a fixed key set + bounded numeric ranges. Updates additionally enforce monotonicity: `attempts` can only grow, `stars` can only improve, `firstClearedAt` is locked after the first write. A client can never delete a progress doc.

### 5.1 Tier-unlock derivation

We do **not** persist tier-lock state. It's a pure function of `levelProgress`:

```dart
TierState stateFor(DifficultyTier tier, Set<int> clearedLevels) {
  final tierLevels = {for (var i = tier.start; i <= tier.end; i++) i};
  final cleared = tierLevels.intersection(clearedLevels);

  if (cleared.length == tier.totalLevels) return TierCompleted(tier);
  if (cleared.isEmpty && !_previousTierCompleted(tier, clearedLevels)) {
    return TierLocked(tier, unlockHint: 'finish ${tier.previous.label}');
  }
  return TierInProgress(tier, levelsCompleted: cleared.length);
}
```

A tier unlocks when the **previous tier is 100% cleared**. `tutorial` is always unlocked. This matches what the stubbed `soloProgressProvider` already returns — the only change when persistence lands is swapping the hardcoded list for a derivation from a `Set<int> clearedLevels` exposed by `SoloProgressRepository`.

### 5.2 Star rule (locked default)

| Stars | Condition |
|---|---|
| 3 | Cleared with 3 lives left AND time ≤ `arrowCount * 1.5s` |
| 2 | Cleared with ≥ 2 lives left |
| 1 | Cleared at all |
| 0 | Not yet cleared |

Stars are computed client-side from `timeMs` and `livesLeft` before the Firestore write. The rules enforce only `0 ≤ stars ≤ 3` and monotonic improvement — they don't recompute the formula, since solo stars are vanity (no leaderboard tie-in).

### 5.3 Derived counts (no persisted rollups)

The home/profile screens display:
- `solvedCount` = number of `levelProgress` docs
- `highestTierCleared` = the most-advanced tier in which the count of cleared docs equals that tier's `totalLevels`

Both are computed in `SoloProgressRepository` from the live snapshot stream. No CF or denormalized user-doc field is involved. With ≤ 200 docs per user, the cost is trivial and Firestore's local cache means subsequent reads hit no network.

---

## 6. Daily puzzle — schema (when shipped, v1.1)

> Not in scope for the initial release per `plan.md` Phase 5, but the schema below reserves the namespace so we don't need to migrate later.

```typescript
dailyPuzzles/{YYYY-MM-DD}: {
  date:           string,                 // 'YYYY-MM-DD' UTC
  puzzleSeed:     string,                 // 'daily_{YYYY-MM-DD}'
  difficultyTier: string,                 // rotating per day-of-week
  arrowCount:     number,
  parTimeMs:      number,
}

users/{uid}/dailyResults/{YYYY-MM-DD}: {
  date:           string,
  finishTimeMs:   number | null,          // null if attempted but not cleared
  livesUsed:      number,
  completedAt:    timestamp,
}
```

The daily puzzle doc itself is generated by a scheduled CF at 00:00 UTC. Clients read it like a static asset (cached locally).

---

## 7. Economy — coins, XP, level

### 7.1 XP curve (locked)

```
xpForLevel(L) = 100 * L * (L + 1) / 2     // 100, 300, 600, 1000, 1500, ...
```

Level 1 starts at 0 XP. Level-up happens when cumulative XP crosses the next threshold. Computed wherever XP is awarded (client-side for solo, server-side for ranked) and written atomically.

### 7.2 Reward table (per `lld.md` §10, restated with locked numbers)

> **v1 gap (2026-05-24)**: solo rewards in the table below require server-side enforcement of the daily cap, which means a CF. Since we decided solo writes go direct-to-Firestore with no CF, **solo doesn't grant coins/XP in v1** — only the `levelProgress` doc + stars get written. Coins/XP/level on the user doc stay at starting values until ranked CFs ship. Revisit when adding the ranked CF batch.


| Source | Coins | XP | Cap |
|---|---|---|---|
| Solo first clear (1★) | 20 | 50 | shares 500-coin/day cap |
| Solo first clear (2★) | 35 | 75 | ↑ |
| Solo first clear (3★) | 50 | 100 | ↑ |
| Solo replay improving best time | 5 | 10 | ↑ |
| Ranked win | 50 | 100 | uncapped |
| Ranked loss | 10 | 25 | uncapped |
| Ranked draw | 25 | 50 | uncapped |
| Daily puzzle complete | 100 | 200 | once per day (v1.1) |
| 7-day streak milestone | 250 | 500 | one-time bonus per streak |
| Friend room participant | 5 | 10 | max 20 rooms/day |

### 7.3 Daily cap tracking

```typescript
users/{uid}/dailyEarnings/{YYYY-MM-DD}: {
  date:               string,
  soloCoinsEarned:    number,         // counts against 500-coin/day cap
  roomRacesParticipated: number,      // counts against 20-rooms/day cap
}
```

CFs read this doc transactionally before granting capped rewards. Doc auto-creates on first write of the day.

---

## 8. Leaderboard — query design

Locked scope: **global, all-time, ELO-sorted, single view.**

### 8.1 Eligibility gate

Players must have `rankedGamesPlayed >= 10` to appear on the leaderboard. This prevents a fresh account at default 1200 ELO from polluting the top of the list, and discourages alt-account boosting (you have to play 10 real ranked games to even show up).

### 8.2 The query

```dart
final topPlayers = await firestore
    .collection('users')
    .where('rankedGamesPlayed', isGreaterThanOrEqualTo: 10)
    .where('bannedUntil', isNull: true)
    .orderBy('elo', descending: true)
    .orderBy('uid')                  // deterministic tiebreak; required for stable cursor
    .limit(50)
    .get();
```

Required composite index:
```
collection: users
fields:     rankedGamesPlayed Asc, bannedUntil Asc, elo Desc, uid Asc
```

### 8.3 Pagination

Cursor-based using the last visible doc:

```dart
.startAfterDocument(lastVisible).limit(50)
```

Load 50 at a time, infinite scroll. No total-count query (Firestore aggregation count costs reads at scale).

### 8.4 "My rank" — the hard problem

Finding "you are #4,829" exactly requires either a count of users with higher ELO (1 read per scan — expensive), or a maintained rank index. v1 approach:

- **For top 1000 ELOs**: show exact rank. Query `where('elo', '>', myElo).count()` is bounded (≤ 1000 docs) and uses Firestore count aggregation (1 read).
- **Below top 1000**: show bucketed rank ("top 25%", "top 50%"). Bucket thresholds come from a `leaderboard_stats/_singleton` doc updated daily by a scheduled CF that samples ELO percentiles.

```typescript
leaderboard_stats/_singleton: {
  updatedAt:         timestamp,
  totalEligibleUsers: number,
  p99Elo:            number,   // top 1%
  p95Elo:            number,
  p75Elo:            number,
  p50Elo:            number,
  p25Elo:            number,
}
```

This dodges the per-query rank-computation cost while still giving the player a meaningful number.

### 8.5 Realtime updates

The leaderboard screen uses `.snapshots()` on the top-50 query so a score change re-sorts visibly. The "my rank" pill is refreshed on screen-open only (not live) — it's just one read per open and recomputing it on every ELO write is expensive for the user themselves.

---

## 9. Domain entities (Dart) — what to put in `lib/`

Below is the contract surface only. Implementations follow `data/` DTOs translating to/from Firestore.

### 9.1 `lib/features/profile/domain/entities/user_profile.dart`

```dart
class UserProfile {
  const UserProfile({
    required this.uid,
    required this.displayName,
    required this.photoUrl,
    required this.createdAt,
    required this.lastSeenAt,
    required this.coins,
    required this.xp,
    required this.level,
    required this.elo,
    required this.rankedWins,
    required this.rankedLosses,
    required this.rankedDraws,
    required this.rankedGamesPlayed,
    required this.currentStreak,
    required this.longestStreak,
    required this.lastStreakDay,
    required this.bannedUntil,
  });

  final String uid;
  final String displayName;
  final String? photoUrl;
  final DateTime createdAt;
  final DateTime lastSeenAt;

  final int coins;
  final int xp;
  final int level;

  final int elo;
  final int rankedWins;
  final int rankedLosses;
  final int rankedDraws;
  final int rankedGamesPlayed;

  final int currentStreak;
  final int longestStreak;
  final String? lastStreakDay; // 'YYYY-MM-DD'

  final DateTime? bannedUntil;

  // Derived ELO bracket label used by profile screen / rank pill
  String get rankTitle => switch (elo) {
    < 1000 => 'wood',
    < 1200 => 'bronze',
    < 1400 => 'silver',
    < 1700 => 'gold',
    < 2000 => 'platinum',
    < 2300 => 'diamond',
    _      => 'master',
  };

  int get xpIntoCurrentLevel { /* level math */ }
  int get xpForNextLevel     { /* level math */ }
}
```

### 9.2 `lib/features/ranked/domain/entities/ranked_match.dart`

```dart
sealed class RankedMatchState { ... }
class RankedMatchRacing      extends RankedMatchState { ... }
class RankedMatchResolving   extends RankedMatchState { ... }
class RankedMatchFinished    extends RankedMatchState {
  final MatchOutcome outcome;
  final String? winnerId;
  final MatchResolution resolution;
  final int p1EloChange;
  final int p2EloChange;
}

enum MatchOutcome { p1Win, p2Win, draw, bothForfeit }
enum MatchResolution { cleared, timeUp, forfeit }

class RankedMatch {
  final String matchId;
  final OpponentInfo me;            // local player's snapshot
  final OpponentInfo opponent;
  final String puzzleSeed;
  final int arrowCount;
  final DifficultyTier tier;
  final DateTime startedAt;
  final DateTime deadlineAt;
  final RankedMatchState state;
}

class OpponentInfo {
  final String uid;
  final String displayName;
  final String? photoUrl;
  final int elo;
  final int arrowsCleared;
  final int livesLeft;
  final bool isOnline;
}

class PlayerResultSubmission {
  final int arrowsCleared;
  final int livesUsed;
  final int? finishTimeMs;
  final bool forfeited;
}
```

### 9.3 `lib/features/rooms/domain/entities/room.dart`

```dart
enum RoomState { lobby, racing, finished }

class Room {
  final String code;
  final String hostId;
  final RoomState state;
  final DateTime createdAt;
  final DateTime? startedAt;
  final DateTime? finishedAt;
  final int roundNumber;
  final String puzzleSeed;
  final DifficultyTier tier;
  final int maxPlayers;
  final List<RoomPlayer> players;

  bool get isHost(String uid) => uid == hostId;
  bool get isFull              => players.length >= maxPlayers;
}

class RoomPlayer {
  final String uid;
  final String displayName;
  final String avatarColor;       // 6-char hex; deterministic from uid
  final DateTime joinedAt;
  final bool isReady;
  final int arrowsCleared;
  final int? finishTimeMs;
  final int? finalRank;
  final bool forfeited;
}
```

### 9.4 `lib/features/leaderboard/domain/entities/leaderboard_entry.dart`

(File already exists; revisit and align fields.)

```dart
class LeaderboardEntry {
  final String uid;
  final int rank;                  // 1-based, position in current page
  final String displayName;
  final String? photoUrl;
  final int elo;
  final String rankTitle;          // 'gold', 'platinum', etc.
  final int rankedGamesPlayed;
}

class MyRankSnapshot {
  final int? exactRank;            // populated only if in top 1000
  final String bucketLabel;        // 'top 5%', 'top 25%', etc. — always populated
  final int eloDelta24h;           // change in ELO over last 24h, for trend arrow
}
```

### 9.5 `lib/features/solo_campaign/domain/entities/level_result.dart`

```dart
class LevelResult {
  final int levelId;
  final DifficultyTier tier;
  final DateTime firstClearedAt;
  final DateTime lastPlayedAt;
  final int attempts;
  final int bestTimeMs;
  final int bestLivesLeft;
  final int stars;
}
```

---

## 10. Local cache (Hive) — what the client persists offline

| Key | Box | Purpose |
|---|---|---|
| `user_profile` | `profile` | Mirror of `users/{uid}` for instant home-screen render before Firestore wakes |
| ~~`level_progress`~~ | ~~`solo`~~ | ~~Mirror of `levelProgress/*`~~ — dropped 2026-05-24; Firestore SDK's built-in offline cache handles this. |
| `active_ranked_match` | `ranked` | `{matchId, deadlineAt}` so a force-quit-and-reopen during a match lands the user back on the race screen |
| `active_room` | `room` | `{roomCode, state}` same reason as above |
| `daily_earnings` | `economy` | Local mirror to short-circuit cap checks before calling CF |

All boxes are flushed on sign-out.

---

## 11. Cloud Functions catalog (final list)

| Function | Trigger | Inputs | Effect |
|---|---|---|---|
| `enterRankedQueue` | Callable | — | Writes `rankedQueue/{uid}` with current `elo`/`displayName`. Idempotent. |
| `cancelRankedQueue` | Callable | — | Deletes `rankedQueue/{uid}`. |
| `findRankedMatch` | Scheduled (every 5s) | — | Scans queue, pairs eligible users (band logic per §3.1), creates `rankedMatches/{id}`, deletes both from queue, returns nothing (clients see via snapshot). |
| `submitRankedResult` | Callable | `{matchId, arrowsCleared, livesUsed, finishTimeMs?, forfeited}` | Writes `playerNResult` on match doc. If both submitted (or one forfeit), runs resolution algorithm (§3.3). |
| `concludeRankedMatch` | Scheduled at `deadlineAt+10s` (created via Cloud Tasks at match start) | — | Forces resolution with whatever results are present. |
| `generateRoomCode` | Callable | — | Returns a 6-char code (excludes 0/O/1/I/L), collision-checked, reserved via empty doc. |
| `createRoom` | Callable | `{tier}` | Calls `generateRoomCode`, creates `rooms/{code}` with host as sole player. |
| `submitRoomResult` | Callable | `{roomCode, arrowsCleared, livesUsed, finishTimeMs?}` | Writes per-player result, ranks when all players done. |
| `cleanupStaleRooms` | Scheduled (hourly) | — | Deletes rooms past `ttlAt`. |
| `cleanupRankedQueue` | Scheduled (every 5 min) | — | Removes queue entries older than 60s (orphaned by client crashes). |
| `rotateDailyPuzzle` | Scheduled (00:00 UTC) | — | Writes `dailyPuzzles/{today}`. (v1.1) |
| `refreshLeaderboardStats` | Scheduled (daily 02:00 UTC) | — | Recomputes `leaderboard_stats/_singleton` percentiles. |
| `onUserDelete` | Firestore trigger on `users/{uid}` deletion | — | Scrubs displayName from past match docs (replace with "deleted user"), removes from queue, cancels active room slot. |

### 11.1 What clients never call directly

Anything that writes to `coins`, `elo`, `xp`, `rankedWins/Losses/Draws`, match `outcome`, `winnerId`, or room `state`. All of these go through CFs.

---

## 12. Security rules — delta from `plan.md` §5

The base rules in `plan.md` §5 mostly stand. Apply these changes:

```javascript
// users: same as before, but the privileged-field list expands:
match /users/{uid} {
  allow read: if isSignedIn();
  allow create: if isOwner(uid)
    && request.resource.data.elo == 1200
    && request.resource.data.coins == 0
    && request.resource.data.xp == 0
    && request.resource.data.level == 1
    && request.resource.data.rankedWins == 0
    && request.resource.data.rankedLosses == 0
    && request.resource.data.rankedDraws == 0
    && request.resource.data.rankedGamesPlayed == 0;
  allow update: if isOwner(uid)
    && !request.resource.data.diff(resource.data).affectedKeys().hasAny([
      'coins','elo','xp','level',
      'rankedWins','rankedLosses','rankedDraws','rankedGamesPlayed',
      'currentStreak','longestStreak','lastStreakDay',
      'bannedUntil',
      'uid','createdAt'
    ]);

  match /levelProgress/{levelId} {
    allow read: if isOwner(uid);
    // Direct client writes — see firestore.rules for the field whitelist
    // and monotonicity constraints.
    allow create, update: if isOwner(uid);
    allow delete: if false;
  }
  match /dailyEarnings/{date} {
    allow read: if isOwner(uid);
    allow write: if false; // CF only
  }
  match /dailyResults/{date} {
    allow read: if isOwner(uid);
    allow write: if false; // CF only
  }
}

// Leaderboard stats: world-readable
match /leaderboard_stats/{doc} {
  allow read: if isSignedIn();
  allow write: if false;
}
```

The create rule enforces starting values — a client can't sign up with 5000 ELO.

---

## 13. Required Firestore indexes

```
collection: users
  fields: rankedGamesPlayed Asc, bannedUntil Asc, elo Desc, uid Asc   // leaderboard

collection: rankedQueue
  fields: elo Asc, enqueuedAt Asc                                       // pairing scan

collection: users/{uid}/levelProgress
  fields: tier Asc, firstClearedAt Asc                                  // tier rollups
```

No others needed for v1.

---

## 14. Anti-cheat checks (server-side)

Run inside `submitRankedResult` (solo writes are client-direct per §5 — security rules carry the bounds checks for that path):

| Check | Failure response |
|---|---|
| `arrowsCleared` ≤ `match.arrowCount` | Reject submission, log to Crashlytics, do not penalize (could be bug) |
| `finishTimeMs` ≥ `arrowCount * 200ms` (humanly tappable minimum) | Same as above |
| `submittedAt` ≤ `deadlineAt + 10s` | Reject as `forfeited` |
| `livesUsed` ≤ 3 | Reject |
| For solo: `timeMs` ≥ floor based on `arrowCount * 150ms` | Don't award coins; still record attempt |
| Daily coin cap exceeded | Cap the award at remaining quota; return `cappedAt` field in response |
| User `bannedUntil > now` | Reject all writes |

Repeat offenses (3 rejections in a rolling 24h window, tracked via a `users/{uid}/_security/violations` doc) auto-set `bannedUntil = now + 7d`.

---

## 15. Things explicitly NOT in v1 (so no one builds them by accident)

- No friends list, no friend graph, no friend search, no friend notifications
- No cosmetic shop, no `cosmetics/` collection, no equipped item, no skin
- No Apple sign-in, no anonymous sign-in, no email/password (Google only)
- No daily puzzle (v1.1)
- No country/regional leaderboards
- No weekly leaderboard resets
- No clans/teams
- No chat in friend rooms (avoids moderation overhead in v1)
- No replay system
- No best-of-N ranked matches
- No iOS, web, or desktop builds

---

## 16. Open decisions still to make

These don't block v1 design but should be answered before Phase 5 implementation:

1. **Ranked difficulty tier** — for v1 we use `medium` for all matches. Later: pick from a pair's avg ELO. Confirm scope.
2. **Time-zone for daily streak boundary** — currently "user's local TZ". Could move to UTC for simpler CF logic. Trade-off: fairness to APAC users vs. consistency.
3. **Display name uniqueness** — currently not enforced. Two players can share "Alex". OK for v1 (uid is the canonical identity) but might want to enforce for ranked-LB readability.
4. **Region** — single Firestore region (recommend `asia-south1` for India market). Confirm before enabling.
5. **Account-deletion grace period** — does deletion happen immediately, or is there a 30-day soft-delete window? GDPR-friendly default would be immediate, with explicit confirmation.

---

— END OF DATA DESIGN —
