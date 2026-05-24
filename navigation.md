# Arrowknot — Screen Navigation Map

> Reference for *when* each screen appears in the user journey. Pair this with `ARROWKNOT_PLAN.md` (what to build) and `ARROWKNOT_LLD.md` (how it works internally). This document is for routing logic only.

---

## Table of Contents

1. [Screen Inventory](#1-screen-inventory)
2. [Navigation Tree (Visual)](#2-navigation-tree-visual)
3. [Entry Flow — App Launch](#3-entry-flow--app-launch)
4. [Path 1 — Solo Campaign](#4-path-1--solo-campaign)
5. [Path 2 — Ranked 1v1](#5-path-2--ranked-1v1)
6. [Path 3 — Friend Room](#6-path-3--friend-room)
7. [Path 4 — Profile & Settings](#7-path-4--profile--settings)
8. [Navigation Rules](#8-navigation-rules)
9. [Back Button Behavior](#9-back-button-behavior)
10. [Deep Linking & Reconnection](#10-deep-linking--reconnection)
11. [Router Configuration (go_router)](#11-router-configuration-go_router)
12. [Quick Reference Table](#12-quick-reference-table)

---

## 1. Screen Inventory

Every screen designed for v1, grouped by feature area.

### Onboarding (2 screens)
- `splash` — initial app load, runs bootstrap
- `sign_in` — Google + Apple sign-in

### Home (1 screen)
- `home` — landing page after auth, 4 mode tiles, bottom nav

### Solo (5 screens)
- `tier_select` — choose difficulty tier (Tutorial → Master)
- `tier_levels` — 4-column grid of levels within a tier
- `level_detail` — bottom sheet showing best stats + play button
- `solo_gameplay` — board, timer, pause button
- `solo_paused` — overlay with resume/restart/home
- `solo_solved` — overlay with time + play again

### Ranked (3 screens)
- `matchmaking` — searching for opponent
- `ranked_gameplay` — board + live opponent progress
- `ranked_result` — winner reveal + ELO change

### Friend Room (4 screens)
- `room_entry` — create or join with code
- `room_lobby` — waiting for players, host can start
- `room_gameplay` — board + live standings strip
- `room_results` — temporary leaderboard

### Profile (3 screens)
- `profile` — stats, badges, settings, sign-out
- `edit_name` — bottom sheet
- `delete_account` — confirmation dialog

### Leaderboard (1 screen)
- `leaderboard` — global ranks (tabs: global / friends / weekly)

### Shop (1 screen)
- `shop` — cosmetics (tabs: skins / themes / avatars)

**Total: 20 distinct screens.**

---

## 2. Navigation Tree (Visual)

```
                       app launch
                           │
                           ▼
                       ┌────────┐
                       │ splash │
                       └────┬───┘
              ┌────────────┴────────────┐
              │                         │
       first launch                returning user
              ▼                         │
        ┌─────────┐                     │
        │ sign-in │                     │
        └────┬────┘                     │
             └────────────┬─────────────┘
                          ▼
                      ┌──────┐
                      │ home │
                      └──┬───┘
        ┌────────┬───────┼───────┬────────┐
        ▼        ▼       ▼       ▼        ▼
      solo    ranked   room   ranks    profile
        │        │       │     (leaderboard) │
        ▼        ▼       ▼               │
   tier_select  match-  room_entry      ├─ edit_name
        │      making    │              └─ delete_account
        ▼        │       ├─ create
   tier_levels   │       │     │
        │        │       ▼     ▼
        ▼        │   room_lobby
   level_detail  │       │
        │        │       │ host starts
        ▼        ▼       ▼
   solo_     ranked_  room_
   gameplay  gameplay gameplay
        │        │       │
        ├─paused  │       │
        │        │       │
        ▼        ▼       ▼
   solo_     ranked_  room_
   solved    result   results
                              │
                              ▼
                       shop ◀──── (from home bottom nav)
```

---

## 3. Entry Flow — App Launch

### Scenario A — First launch

1. **`splash`** — Bootstrap initializes Firebase, Hive, Crashlytics. Auth check returns null user.
2. Auto-navigate to **`sign_in`** after splash assets load (≥800ms minimum so logo is visible).
3. User taps "continue with google" → OAuth flow → Firestore user doc created with defaults (elo=1200, coins=100).
4. Auto-navigate to **`home`**.

### Scenario B — Returning user (signed in)

1. **`splash`** — Bootstrap runs. Auth check returns existing user.
2. Fetch latest user doc from Firestore.
3. Auto-navigate to **`home`** (skip sign-in entirely).

### Scenario C — Returning user (token expired)

1. **`splash`** — Auth check throws. Treat as signed out.
2. Auto-navigate to **`sign_in`**. User re-authenticates with one tap (Google account picker shows their existing account).
3. Auto-navigate to **`home`**.

### Timing

- Splash visible for **minimum 800ms**, **maximum 2.5s**.
- If bootstrap completes in <800ms, hold the splash. Don't flash through it.
- If bootstrap takes >2.5s, show a small spinner under the logo. Past 5s, show "having trouble connecting…" with retry.

---

## 4. Path 1 — Solo Campaign

This is the only path with multiple screens before gameplay starts.

### Standard flow (first time playing a tier)

```
home
  ↓ (tap "solo" tile)
tier_select
  ↓ (tap a tier card — e.g., "medium")
tier_levels
  ↓ (tap a level node — e.g., "42")
level_detail (bottom sheet)
  ↓ (tap "play")
solo_gameplay
  ↓ (tap last arrow, board clears)
solo_solved (overlay)
  ↓ (tap "play again")
solo_gameplay (same level, new puzzle seed)
```

### Continue flow (resuming current level)

The home screen's "continue level X" hero card jumps directly to gameplay, **skipping tier_select, tier_levels, and level_detail**.

```
home
  ↓ (tap "continue level 42" hero card)
solo_gameplay
```

### Next-level flow (after solving)

When a player solves a level, the solved overlay's primary button can be "play again" (same level, new seed) or "next level" (advance to N+1). For "next level":

```
solo_solved
  ↓ (tap "next level")
solo_gameplay (level N+1)
```

This skips tier_levels — players stay in flow without going back to the grid.

### Pause flow

```
solo_gameplay
  ↓ (tap pause button)
solo_paused (overlay, timer freezes)
  ↓ (tap resume)
solo_gameplay (timer resumes)
```

Paused is an *overlay*, not a separate route. The gameplay screen stays mounted.

### Restart flow

```
solo_paused
  ↓ (tap restart)
solo_gameplay (same level, fresh state — timer reset to 00:00, board reset)
```

### Back-to-home from gameplay

```
solo_gameplay → back button → confirm dialog "leave this puzzle?"
  ├─ stay → solo_gameplay
  └─ leave → home (progress not saved)
```

The confirm dialog is critical. Players who accidentally swipe back during a puzzle would lose their work otherwise.

### Tier completion flow

When a player solves the final level of a tier:

```
solo_solved (with extra tier-complete badge animation)
  ↓ (tap continue)
tier_levels (with completion checkmark visible)
  ↓ (tap back)
tier_select (next tier card now unlocked, with "new!" badge)
```

---

## 5. Path 2 — Ranked 1v1

Short flow because matchmaking does most of the work.

### Standard flow

```
home
  ↓ (tap "ranked 1v1" tile)
matchmaking
  ↓ (cloud function pairs user with opponent, ~3-8s wait)
ranked_gameplay (auto-navigate when match created)
  ↓ (both players finish, server settles result)
ranked_result (auto-navigate when state="finished")
  ↓ (tap "play again")
matchmaking (new opponent search)
  │
  └─ (tap "home") → home
```

### Cancel matchmaking

```
matchmaking
  ↓ (tap "cancel search")
home (CF removes user from queue)
```

### Disconnect mid-match

```
ranked_gameplay → connection lost → reconnection toast
  ├─ reconnects within 10s → ranked_gameplay (state synced)
  └─ no reconnect → ranked_result (forfeit, opponent wins)
```

If the user backgrounds the app:
- iOS: suspends immediately → counts as disconnect
- Android: 10s grace period before disconnect

### Opening app mid-match

If the user force-quits during a ranked match and reopens:

```
splash → router checks active match in Firestore
  ↓ (active match found, state="racing")
ranked_gameplay (resume in progress)
```

---

## 6. Path 3 — Friend Room

Two sub-flows: host vs joiner.

### Host flow

```
home
  ↓ (tap "friend room" tile)
room_entry
  ↓ (tap "create room")
room_lobby (with 6-char code displayed, copy/share buttons)
  ↓ (wait for friends to join, then tap "start race")
room_gameplay (all players see same puzzle)
  ↓ (player finishes board)
room_gameplay (continues until all finish OR 90s timeout)
  ↓ (state="finished" — auto-navigate)
room_results
  ↓ (tap "play again")
room_gameplay (same room, new puzzleSeed)
  │
  └─ (tap "leave") → home
```

### Joiner flow

```
home
  ↓ (tap "friend room" tile)
room_entry
  ↓ (type/paste room code, tap "join")
room_lobby (shows host + other joiners, no start button for non-host)
  ↓ (host taps start — auto-navigate when state changes)
room_gameplay
  ↓ ...same as host from here
```

### Late join during lobby

```
room_lobby → host taps start → state="racing"
  └─ player still on lobby screen → auto-navigate to room_gameplay
```

### Rejoin after disconnect

```
home → tap "friend room" → room_entry → type same code → room_lobby
  └─ if state="racing", auto-navigate to room_gameplay with current progress
  └─ if state="finished", auto-navigate to room_results
```

### Opening app mid-room

```
splash → router checks active room membership
  ↓ (user is in a room, state="racing")
room_gameplay
```

---

## 7. Path 4 — Profile & Settings

### Standard flow

```
home
  ↓ (tap profile icon in bottom nav)
profile
  ├─ tap edit pencil on avatar → edit_name (bottom sheet)
  ├─ tap delete account → delete_account (confirmation dialog)
  ├─ tap sign out → confirm → home (now signed out, redirect to sign_in)
  └─ tap settings rows → respective sub-screens (notifications, privacy, help)
```

### Edit name flow

```
profile → edit pencil
  ↓
edit_name (bottom sheet)
  ├─ tap save → update Firestore → profile (with new name)
  └─ tap cancel → profile (no change)
```

### Delete account flow

```
profile → delete account button
  ↓
delete_account (confirmation dialog with type-to-confirm)
  ├─ type "delete" + tap delete → reauthenticate → CF.deleteUserAccount → sign out → sign_in
  └─ tap cancel → profile
```

---

## 8. Navigation Rules

Universal rules that apply across all flows.

### Rule 1 — Auth gate

Splash and sign-in only appear when there's no authenticated user. Once signed in, going back from any screen never returns to sign-in. Sign-out from profile explicitly redirects there.

### Rule 2 — Modal overlays don't unmount underlying screens

Paused, Solved, Edit Name, Delete Account — these are overlays/sheets/dialogs. The screen underneath stays mounted with state preserved. This matters for:

- **Paused**: timer state preserved, no animation reset on resume
- **Solved**: cleared board stays visible behind the celebration card
- **Edit Name**: profile data stays loaded under the bottom sheet

Use `showModalBottomSheet`, `showDialog`, or `Stack` with `Positioned` overlays — never push a new route.

### Rule 3 — State changes drive multiplayer navigation

In ranked and room flows, navigation is *not* triggered by button taps alone. The button writes to Firestore; the snapshot listener detects the state change; the router navigates. This guarantees all players move together.

Example for room:
```dart
// WRONG (race condition prone):
onPressed: () async {
  await startRace(roomCode);
  context.go('/room/play/$roomCode');  // host moves first
}

// RIGHT (state-driven):
onPressed: () async {
  await startRace(roomCode);  // writes state="racing" to Firestore
  // navigation happens via snapshot listener — see below
}

ref.listen(roomProvider(roomCode), (prev, next) {
  if (next.valueOrNull?.state == RoomState.racing) {
    context.go('/room/play/$roomCode');  // all clients trigger this
  }
});
```

### Rule 4 — Continue-card shortcut

The home screen's "continue level X" card is the *single* shortcut that skips levels worth of UI. It exists because returning players want to resume in one tap, not three. No other shortcut bypasses navigation hierarchy.

### Rule 5 — Solo gameplay never auto-advances

After solving a level, the user must tap "next level" or "play again." Never auto-advance — this gives the player a moment to feel the win.

### Rule 6 — Multiplayer gameplay auto-advances

Ranked and room results screens appear automatically when state flips to "finished." Players don't tap to see results; results appear when ready.

### Rule 7 — Bottom nav persistent only on top-level screens

Bottom nav (home, ranks, shop, profile) is visible on those 4 screens *only*. Gameplay, matchmaking, lobby, results — no bottom nav. The user is in flow; chrome would distract.

### Rule 8 — Tier select skipped on replay

When a player completes a solo level and taps "next level" or "play again," they stay in the gameplay screen. Tier select only appears when explicitly navigated to (from home → solo).

---

## 9. Back Button Behavior

Android hardware back button + iOS swipe-back gesture.

| From screen | Back goes to | Notes |
|---|---|---|
| `splash` | exit app | No back during bootstrap |
| `sign_in` | exit app | Pre-auth, nothing to go back to |
| `home` | exit app (with confirm) | Show "exit Arrowknot?" |
| `tier_select` | `home` | |
| `tier_levels` | `tier_select` | |
| `level_detail` (sheet) | dismiss sheet → `tier_levels` | |
| `solo_gameplay` | confirm dialog → `tier_levels` or `home` | "leave this puzzle?" |
| `solo_paused` | dismiss → `solo_gameplay` | Same as tapping resume |
| `solo_solved` | `tier_levels` | Or stays on overlay if no clear back target |
| `matchmaking` | cancel matchmaking → `home` | |
| `ranked_gameplay` | confirm dialog → forfeit → `home` | "forfeit match? lose elo" |
| `ranked_result` | `home` | |
| `room_entry` | `home` | |
| `room_lobby` | confirm dialog → leave room → `home` | "leave the room?" |
| `room_gameplay` | confirm dialog → leave room → `home` | "leave the race?" |
| `room_results` | `home` | |
| `profile` | `home` | |
| `edit_name` (sheet) | dismiss → `profile` | |
| `delete_account` (dialog) | dismiss → `profile` | |
| `leaderboard` | `home` | |
| `shop` | `home` | |

### Confirm dialogs

Use them when:
- Active gameplay would be lost (`solo_gameplay`, `ranked_gameplay`, `room_gameplay`)
- Active session would be abandoned (`room_lobby`)
- Account or app exit (`home`, profile destructive actions)

Don't use them for:
- Passive screens (browsing levels, viewing leaderboard)
- Modal dismissals (sheets, dialogs auto-dismiss without confirm)

---

## 10. Deep Linking & Reconnection

When the app cold-starts, the router needs to figure out where the user *should* be — not just go to home blindly.

### Routing decision tree on cold start

```
splash completes bootstrap
  ↓
check FirebaseAuth.currentUser
  ├─ null → sign_in
  └─ exists ↓
    ↓
check Firestore for active match
  ├─ active ranked match (state != "finished") → ranked_gameplay
  ├─ active room membership (state="racing") → room_gameplay
  ├─ active room membership (state="lobby") → room_lobby
  ├─ active room membership (state="finished", not yet seen) → room_results
  └─ none → home
```

### Why this matters

A player force-quits during a friend room race. They reopen the app 30 seconds later. Without this logic, they land on home and have lost their race. With this logic, they land back in the race exactly where they left off, with their progress synced from RTDB.

### Implementation hint

Track "active session" with a single Firestore query at startup:

```dart
final activeSession = await ref.read(activeSessionRepositoryProvider).check();
return switch (activeSession) {
  ActiveRankedMatch(matchId: final id) => '/ranked/play/$id',
  ActiveRoom(code: final c, state: RoomState.racing) => '/room/play/$c',
  ActiveRoom(code: final c, state: RoomState.lobby) => '/room/lobby/$c',
  ActiveRoom(code: final c, state: RoomState.finished) => '/room/result/$c',
  null => '/home',
};
```

### Share links (future enhancement, not v1)

If you ever support sharing a room code as a deep link (`arrowknot://room/7K9P2X`), the router should:

1. Parse the code from the URL
2. Authenticate the user (if not signed in, go to sign_in then resume)
3. Validate the room exists and isn't full
4. Auto-join and navigate to `room_lobby`

Don't build this in v1. Mention only because the routing layer should be structured to support it later (use `go_router`'s path parameters, not custom navigation).

---

## 11. Router Configuration (go_router)

Full route definitions for Claude Code to implement.

```dart
final routerProvider = Provider<GoRouter>((ref) {
  return GoRouter(
    initialLocation: '/splash',
    refreshListenable: GoRouterRefreshStream(
      FirebaseAuth.instance.authStateChanges(),
    ),
    redirect: (ctx, state) async {
      final loc = state.matchedLocation;
      final user = FirebaseAuth.instance.currentUser;

      // Allow splash and sign-in regardless of auth state
      if (loc == '/splash' || loc == '/sign-in') return null;

      // Not signed in → sign-in
      if (user == null) return '/sign-in';

      // Cold-start active session redirect (only from /home or /splash)
      if (loc == '/home' || loc == '/splash') {
        final active = await ref.read(activeSessionRepositoryProvider).check();
        return active?.toRoute();
      }

      return null;
    },
    routes: [
      GoRoute(path: '/splash', builder: (_, __) => const SplashScreen()),
      GoRoute(path: '/sign-in', builder: (_, __) => const SignInScreen()),

      GoRoute(
        path: '/home',
        builder: (_, __) => const HomeScreen(),
        routes: [
          GoRoute(
            path: 'solo',
            builder: (_, __) => const TierSelectScreen(),
            routes: [
              GoRoute(
                path: 'tier/:tier',
                builder: (_, s) => TierLevelsScreen(
                  tier: DifficultyTier.fromString(s.pathParameters['tier']!),
                ),
              ),
              GoRoute(
                path: 'play/:levelId',
                builder: (_, s) => SoloGameScreen(
                  levelId: int.parse(s.pathParameters['levelId']!),
                ),
              ),
            ],
          ),
          GoRoute(
            path: 'ranked',
            builder: (_, __) => const MatchmakingScreen(),
            routes: [
              GoRoute(
                path: 'play/:matchId',
                builder: (_, s) => RankedGameScreen(
                  matchId: s.pathParameters['matchId']!,
                ),
              ),
              GoRoute(
                path: 'result/:matchId',
                builder: (_, s) => RankedResultScreen(
                  matchId: s.pathParameters['matchId']!,
                ),
              ),
            ],
          ),
          GoRoute(
            path: 'room',
            builder: (_, __) => const RoomEntryScreen(),
            routes: [
              GoRoute(
                path: 'lobby/:code',
                builder: (_, s) => RoomLobbyScreen(
                  roomCode: s.pathParameters['code']!,
                ),
              ),
              GoRoute(
                path: 'play/:code',
                builder: (_, s) => RoomGameScreen(
                  roomCode: s.pathParameters['code']!,
                ),
              ),
              GoRoute(
                path: 'result/:code',
                builder: (_, s) => RoomResultsScreen(
                  roomCode: s.pathParameters['code']!,
                ),
              ),
            ],
          ),
          GoRoute(path: 'leaderboard', builder: (_, __) => const LeaderboardScreen()),
          GoRoute(path: 'shop', builder: (_, __) => const ShopScreen()),
          GoRoute(path: 'profile', builder: (_, __) => const ProfileScreen()),
        ],
      ),
    ],
  );
});
```

### What's a route vs an overlay

| UI | Use this |
|---|---|
| `paused` | `Stack` overlay on `SoloGameScreen` |
| `solved` | `Stack` overlay on `SoloGameScreen` |
| `level_detail` | `showModalBottomSheet` from `TierLevelsScreen` |
| `edit_name` | `showModalBottomSheet` from `ProfileScreen` |
| `delete_account` | `showDialog` from `ProfileScreen` |
| Confirm dialogs (leave puzzle, forfeit, etc.) | `showDialog` |

Everything else is a route.

---

## 12. Quick Reference Table

For each screen, when it appears and where it came from.

| Screen | Appears when | Common entry point |
|---|---|---|
| `splash` | App cold-start | OS launch |
| `sign_in` | No authenticated user | After splash, or after sign-out |
| `home` | Signed-in user with no active session | After sign-in, or back from any feature |
| `tier_select` | User taps "solo" tile on home | Home |
| `tier_levels` | User taps a tier card | Tier select |
| `level_detail` | User taps a level node | Tier levels (bottom sheet) |
| `solo_gameplay` | User taps "play" in level detail OR "continue level X" on home OR "play again" / "next level" after solving | Multiple |
| `solo_paused` | User taps pause during solo | Solo gameplay (overlay) |
| `solo_solved` | Last arrow cleared | Solo gameplay (overlay) |
| `matchmaking` | User taps "ranked 1v1" on home | Home |
| `ranked_gameplay` | Cloud Function creates match | After matchmaking, auto-navigated |
| `ranked_result` | Both players finished OR forfeit detected | Ranked gameplay, auto-navigated on state="finished" |
| `room_entry` | User taps "friend room" on home | Home |
| `room_lobby` | Room created OR user joined with code | Room entry |
| `room_gameplay` | Host taps "start race" → state="racing" | All clients auto-navigated |
| `room_results` | All players finished OR timeout | All clients auto-navigated on state="finished" |
| `profile` | User taps profile in bottom nav | Home |
| `edit_name` | User taps edit pencil on avatar | Profile (bottom sheet) |
| `delete_account` | User taps delete account button | Profile (dialog) |
| `leaderboard` | User taps "ranks" in bottom nav | Home |
| `shop` | User taps "shop" in bottom nav | Home |

---

## Open questions before implementation

These need a decision before Phase 1, but don't block earlier phases:

1. **Should sign-out require a confirmation?** Recommend: yes for ranked players (don't lose your ELO accidentally), no for new users. Use the same confirmation always for consistency.

2. **Should the home "continue" card show the current level or the next unsolved level?** Recommend: highest unsolved level — clearer "what's next" semantic.

3. **On ranked result, should "play again" requeue immediately or return to matchmaking screen?** Recommend: requeue immediately, show a small "searching for next opponent…" inline state. Saves a tap.

4. **Should leaving a friend room mid-race penalize the player?** Recommend: no in v1 (friend rooms are casual), revisit if abuse becomes a problem.

— END OF NAVIGATION MAP —