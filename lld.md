# Arrowknot — Low Level Design

> Companion document to `ARROWKNOT_PLAN.md`. This document defines *how* the system works internally — component responsibilities, data flow, state transitions, and the boundaries between layers.

---

## Table of Contents

1. [System Topology](#1-system-topology)
2. [Clean Architecture Layers](#2-clean-architecture-layers)
3. [Riverpod Data Flow](#3-riverpod-data-flow)
4. [Puzzle Engine Internals](#4-puzzle-engine-internals)
5. [Friend Room Lifecycle](#5-friend-room-lifecycle)
6. [Ranked Matchmaking Flow](#6-ranked-matchmaking-flow)
7. [Room State Machine](#7-room-state-machine)
8. [Firestore vs RTDB — Data Placement Rules](#8-firestore-vs-rtdb--data-placement-rules)
9. [Authentication Flow](#9-authentication-flow)
10. [Coin & XP Reward Pipeline](#10-coin--xp-reward-pipeline)
11. [Error Handling Strategy](#11-error-handling-strategy)
12. [Offline & Reconnection Behavior](#12-offline--reconnection-behavior)
13. [Security Boundaries](#13-security-boundaries)
14. [Performance Targets](#14-performance-targets)

---

## 1. System Topology

The system has 3 tiers: the Flutter mobile client, Firebase backend services, and observability tooling. The client is layered internally (Presentation → Domain → Data), and Firebase is split into 4 services with strict responsibility boundaries.

```
┌──────────────────────────────────────────────────────────────────┐
│  FLUTTER CLIENT (iOS + Android)                                  │
│  ┌──────────────┐   ┌──────────────┐   ┌──────────────────┐      │
│  │ Presentation │──▶│   Domain     │◀──│       Data       │      │
│  │  (UI + VMs)  │   │ (pure Dart)  │   │ (Firebase SDKs)  │      │
│  └──────────────┘   └──────────────┘   └──────────────────┘      │
└──────────────────────────────────────────────────────────────────┘
                              │
                              ▼  read/write
┌──────────────────────────────────────────────────────────────────┐
│  FIREBASE BACKEND                                                │
│  ┌────────┐  ┌───────────┐  ┌────────────┐  ┌─────────────────┐  │
│  │  Auth  │  │ Firestore │  │ Realtime   │  │ Cloud Functions │  │
│  │        │  │           │  │ Database   │  │                 │  │
│  │ Google │  │ Users     │  │            │  │ • Matchmaking   │  │
│  │ Apple  │  │ Rooms     │  │ Live race  │  │ • ELO updates   │  │
│  │ UIDs   │  │ Matches   │  │ progress   │  │ • Cleanup jobs  │  │
│  │ Tokens │  │ Levels    │  │ (per-tap)  │  │ • Room codegen  │  │
│  └────────┘  └───────────┘  └────────────┘  └─────────────────┘  │
│                                   │                ▲             │
│                                   └────────────────┘             │
│                                  trigger on writes               │
└──────────────────────────────────────────────────────────────────┘

┌──────────────────────────────────────────────────────────────────┐
│  OBSERVABILITY                                                   │
│  Crashlytics (errors) · Analytics (funnels) · Performance        │
└──────────────────────────────────────────────────────────────────┘
```

### Why this split

| Service | Responsibility | Why this one |
|---|---|---|
| **Auth** | Issue UIDs, validate sessions | Free, manages OAuth complexity, integrates with Firestore rules |
| **Firestore** | Durable state (users, rooms, matches, levels, leaderboard) | Strong consistency, queryable, snapshot listeners for reactive UI |
| **Realtime DB** | Live race progress (every arrow tap) | ~10× cheaper for high-frequency tiny writes, lower latency than Firestore |
| **Cloud Functions** | Privileged writes (coins, ELO, match results) | Prevents client cheating, atomic transactions, scheduled cleanup |

The split is the single most important architectural decision. Firestore holds anything you'd be sad to lose. RTDB holds anything that can be regenerated. Cloud Functions hold anything a malicious client could exploit.

---

## 2. Clean Architecture Layers

The Flutter app is internally layered. Dependencies point **inward only** — Presentation depends on Domain, Data depends on Domain, Domain depends on nothing.

```
┌─────────────────────────────────────────────────────────────────┐
│  PRESENTATION LAYER (Flutter + Riverpod)                        │
│  depends on: Domain only                                        │
│                                                                 │
│  ┌──────────────┐    ┌──────────────┐    ┌──────────────────┐   │
│  │   Screens    │    │  ViewModels  │    │     UI State     │   │
│  │ ConsumerWdgt │    │   Notifier   │    │ Freezed sealed   │   │
│  └──────────────┘    └──────────────┘    └──────────────────┘   │
│         │                   │                       │           │
└─────────┼───────────────────┼───────────────────────┼───────────┘
          ▼                   ▼                       ▼
     calls use cases · watches streams · maps results to UI state

┌─────────────────────────────────────────────────────────────────┐
│  DOMAIN LAYER (Pure Dart)                                       │
│  depends on: nothing — no Flutter, no Firebase                  │
│                                                                 │
│  ┌──────────────┐    ┌──────────────┐    ┌──────────────────┐   │
│  │   Entities   │    │  Use Cases   │    │   Repository     │   │
│  │ Room, User,  │    │ CreateRoom,  │    │   Contracts      │   │
│  │ Arrow, Board │    │ TapArrow     │    │   (abstract)     │   │
│  └──────────────┘    └──────────────┘    └──────────────────┘   │
│                                                       ▲         │
└───────────────────────────────────────────────────────┼─────────┘
                                                       │
                            implements contracts (dependency inversion)

┌─────────────────────────────────────────────────────────────────┐
│  DATA LAYER (Firebase SDKs)                                     │
│  depends on: Domain                                             │
│                                                                 │
│  ┌──────────────┐    ┌──────────────┐    ┌──────────────────┐   │
│  │  Repository  │    │ Data Sources │    │       DTOs       │   │
│  │  Impls       │    │ Firestore,   │    │  JSON ↔ entity   │   │
│  │              │    │ RTDB, Auth   │    │     mapping      │   │
│  └──────────────┘    └──────────────┘    └──────────────────┘   │
└─────────────────────────────────────────────────────────────────┘
```

### Layer responsibilities

**Presentation**
- `ConsumerWidget` screens render UI from state
- ViewModels (Riverpod `Notifier`/`AsyncNotifier`) hold UI state, call use cases on user actions
- UI state classes are immutable Freezed sealed unions (`loading | loaded | error`)
- No Firebase imports. No business logic. No data transformation.

**Domain**
- Entities are immutable Freezed data classes representing real domain concepts (`Room`, `AppUser`, `PuzzleBoard`)
- Use cases are single-responsibility callable classes: `class TapArrow { Future<Result<PuzzleState>> call(...) }`
- Repository contracts are abstract classes declaring what data operations the domain needs
- **Zero framework dependencies** — no Flutter import, no Firebase import. Runs in a Dart VM unit test with no setup.

**Data**
- Repository implementations satisfy domain contracts
- Data sources wrap Firebase SDKs (one per service: `AuthRemoteDataSource`, `FirestoreRoomDataSource`, etc.)
- DTOs are JSON-serializable mirrors of Firebase docs; they convert to/from domain entities
- All Firebase exceptions caught here and converted to `Result<Failure, T>`

### The dependency rule in practice

If you find yourself writing `import 'package:cloud_firestore/cloud_firestore.dart'` anywhere in `domain/` or `presentation/`, you've broken the rule. The fix is to move that code into `data/` and access it through a repository interface defined in `domain/`.

---

## 3. Riverpod Data Flow

This is what happens when Firestore data needs to reach a widget. The pipeline ensures: (a) transformations happen at the right layer, (b) errors are typed, not thrown, (c) subscriptions auto-dispose when widgets unmount.

```
┌─────────────────────────────────────────┐
│  Firestore snapshot stream              │
│  rooms/{code}.snapshots()               │
└────────────────┬────────────────────────┘
                 │ emits raw RoomDto JSON on every change
                 ▼
┌─────────────────────────────────────────┐
│  Data source                            │
│  FirestoreRoomDataSource                │
│  parses JSON → RoomDto                  │
└────────────────┬────────────────────────┘
                 │ Stream<RoomDto>
                 ▼
┌─────────────────────────────────────────┐
│  Repository implementation              │
│  RoomRepositoryImpl                     │
│  maps DTO → Room entity                 │
│  catches FirebaseException → Failure    │
└────────────────┬────────────────────────┘
                 │ Stream<Either<Failure, Room>>
                 ▼
┌─────────────────────────────────────────┐
│  Use case (domain)                      │
│  WatchRoom                              │
│  thin wrapper, may add validation       │
└────────────────┬────────────────────────┘
                 │ Stream<Either<Failure, Room>>
                 ▼
┌─────────────────────────────────────────┐
│  ViewModel (Notifier)                   │
│  RoomLobbyViewModel                     │
│  build() returns Stream<RoomLobbyState> │
│  maps Either → loading/loaded/error     │
└────────────────┬────────────────────────┘
                 │ Stream<RoomLobbyState>
                 ▼
┌─────────────────────────────────────────┐
│  ConsumerWidget                         │
│  RoomLobbyScreen                        │
│  ref.watch(provider).when(...)          │
│  rebuilds on state change               │
└─────────────────────────────────────────┘
```

### Key transformation points

| Boundary | What changes |
|---|---|
| Data source → Repository | Raw JSON → typed DTO |
| Repository → Domain | DTO → Entity, Exception → Failure |
| Domain → Presentation | Entity → UI State (loading/loaded/error) |

### Code shape

```dart
// Data source
class FirestoreRoomDataSource {
  Stream<RoomDto> watchRoom(String code) =>
    _firestore.collection('rooms').doc(code)
      .snapshots()
      .map((snap) => RoomDto.fromJson(snap.data()!));
}

// Repository
class RoomRepositoryImpl implements RoomRepository {
  Stream<Either<Failure, Room>> watchRoom(String code) =>
    _dataSource.watchRoom(code)
      .map((dto) => Right<Failure, Room>(dto.toEntity()))
      .handleError((e) => Left<Failure, Room>(_mapError(e)));
}

// ViewModel
@riverpod
class RoomLobbyViewModel extends _$RoomLobbyViewModel {
  @override
  Stream<RoomLobbyState> build(String code) =>
    ref.watch(roomRepositoryProvider).watchRoom(code).map(
      (either) => either.fold(
        (fail) => RoomLobbyState.error(fail.message),
        (room) => RoomLobbyState.loaded(room),
      ),
    );
}

// Widget
class RoomLobbyScreen extends ConsumerWidget {
  Widget build(BuildContext ctx, WidgetRef ref) {
    final state = ref.watch(roomLobbyViewModelProvider(roomCode));
    return state.when(
      data: (s) => s.map(
        loading: (_) => const LoadingIndicator(),
        loaded: (s) => RoomLobbyView(room: s.room),
        error: (s) => ErrorView(message: s.message),
      ),
      loading: () => const LoadingIndicator(),
      error: (e, _) => ErrorView(message: e.toString()),
    );
  }
}
```

Riverpod auto-cancels the Firestore subscription when the widget unmounts. No manual `dispose()` needed.

---

## 4. Puzzle Engine Internals

The puzzle engine is the heart of the game. It's pure Dart (no Flutter, no Firebase, no async) and is shared across all 3 game modes (solo, ranked, room).

```
┌──────────────────────────┐
│  UI tap event            │
│  GridPosition(row, col)  │
└────────────┬─────────────┘
             │
             ▼
┌──────────────────────────────────────────┐
│  TapArrow use case                       │
│  orchestrates services                   │
└────────────┬─────────────────────────────┘
             │
             ▼
┌──────────────────────────────────────────┐
│  ArrowMovementService.canMove(board,pos) │
│  walks cells in arrow's direction        │
│  until edge or obstacle                  │
└────────────┬─────────────────────────────┘
             │
   ┌─────────┴──────────┐
   │                    │
   ▼                    ▼
┌──────────────┐  ┌────────────────────┐
│ Blocked      │  │ Success            │
│ MoveResult   │  │ MoveResult         │
│  .blocked    │  │  .success(newBoard)│
│ → -1 life    │  │                    │
└──────┬───────┘  └─────────┬──────────┘
       │                    │
       └────────┬───────────┘
                │
                ▼
┌──────────────────────────────────────────┐
│  CheckWinCondition                       │
│  remaining arrows == 0? → won            │
│  lives == 0?           → lost            │
└────────────┬─────────────────────────────┘
             │
             ▼
┌──────────────────────────────────────────┐
│  New PuzzleState                         │
│  immutable, replaces old                 │
│  emitted to ViewModel                    │
└──────────────────────────────────────────┘
```

### Core entities

```dart
enum Direction { up, down, left, right }

@freezed
class Arrow {
  factory Arrow({required Direction direction, required String id}) = _Arrow;
}

@freezed
sealed class Cell {
  factory Cell.arrow(Arrow arrow) = ArrowCell;
  factory Cell.obstacle() = ObstacleCell;
  factory Cell.empty() = EmptyCell;
}

@freezed
class GridPosition {
  factory GridPosition({required int row, required int col}) = _GridPosition;
}

@freezed
class PuzzleBoard {
  factory PuzzleBoard({required List<List<Cell>> grid}) = _PuzzleBoard;

  int get size => grid.length;
  Cell at(GridPosition pos) => grid[pos.row][pos.col];
  int get arrowCount => /* count ArrowCells */;
}

@freezed
class PuzzleState {
  factory PuzzleState({
    required PuzzleBoard board,
    required int livesRemaining,
    required int movesUsed,
    required PuzzleStatus status,
    required List<PuzzleBoard> history,
  }) = _PuzzleState;
}

enum PuzzleStatus { playing, won, lost }

@freezed
sealed class MoveResult {
  factory MoveResult.success(PuzzleBoard newBoard) = MoveSuccess;
  factory MoveResult.blocked(GridPosition blockingPos) = MoveBlocked;
}
```

### Key services

**`ArrowMovementService`** — the rules engine.
```dart
class ArrowMovementService {
  /// Returns true if there's a clear path from `pos` in the arrow's
  /// direction to the edge of the board.
  bool canMove(PuzzleBoard board, GridPosition pos);

  /// Attempts to remove the arrow. Returns success with new board
  /// (arrow removed, cell now empty) or blocked with offending position.
  MoveResult attemptMove(PuzzleBoard board, GridPosition pos);
}
```

**`PuzzleGenerator`** — seeded, deterministic puzzle generation.
```dart
class PuzzleGenerator {
  /// Generates the same board on every device when given the same seed.
  /// Critical for multiplayer — all players see identical puzzles.
  PuzzleBoard fromSeed(String seed, {required int gridSize});
}
```

**`PuzzleSolver`** — BFS over move sequences.
```dart
class PuzzleSolver {
  /// Validates a generated puzzle is solvable.
  bool isSolvable(PuzzleBoard board);

  /// Returns the next safe arrow to tap (powers the hint power-up).
  GridPosition? nextSafeMove(PuzzleBoard board);
}
```

### Immutability is non-negotiable

Every operation returns a *new* `PuzzleState`. Nothing mutates. This gives you:
- **Undo for free** — keep the last N states in `history`
- **Trivial testability** — pure functions, no setup, no teardown
- **Time-travel debugging** — log every state for replay
- **Concurrency safety** — multiplayer can hold optimistic vs server-confirmed states without conflict

### Why the engine doesn't know about multiplayer

The engine takes `(state, action) → new state`. It doesn't know whether the action came from a local tap or a network event. Solo mode passes taps directly. Multiplayer mode wraps tap events in optimistic updates, syncs to RTDB, and reconciles with server confirmations — but the engine itself is unchanged.

---

## 5. Friend Room Lifecycle

Full sequence from "host taps create" through "all players see final standings."

```
Host             Joiners          Firestore        RTDB / CF
 │                 │                  │                │
 │── tap create ───┼─────────────────────────────────▶ │ CF.generateRoomCode
 │                 │                  │ ◀─────────────│ returns "7K9P2X"
 │                 │                  │                │
 │── create room ─────────────────── ▶│                │
 │                 │                  │                │
 │                 │── enter code ──▶ │                │
 │                 │                  │ add player     │
 │                 │                  │                │
 │ ◀──── snapshot: new player list ──│                │
 │                 │ ◀── snapshot ───│                │
 │                 │                  │                │
 │── tap start ────────────────────▶ │                │
 │                 │                  │ state=racing   │
 │                 │                  │                │
 │ ◀── snapshot: state changed ──────│                │
 │                 │ ◀── snapshot ───│                │
 │ navigate to race  navigate to race │                │
 │                 │                  │                │
 │── tap arrow ────────────────────────────────────── ▶│ progress=0.2
 │                 │                  │                │
 │ ◀── live update: standings change ─────────────────│
 │                 │ ◀── live update ──────────────────│
 │                 │                  │                │
 │── board cleared ─────────────────▶ │ finishTime set │
 │                 │                  │                │
 │                 │── board cleared ▶│ finishTime set │
 │                 │                  │                │
 │                 │                  │ ───────────── ▶│ CF.rankRoom
 │                 │                  │ ◀─────────────│ state=finished
 │                 │                  │                │ + finalRank per player
 │                 │                  │                │
 │ ◀── snapshot: results ready ───────────────────────│
 │                 │ ◀── snapshot ────────────────────│
 │ navigate to     │ navigate to      │                │
 │ results screen  │ results screen   │                │
```

### Critical design points

**Navigation is driven by state changes, not button taps.** When the host taps "start race," the host writes `state: "racing"` to Firestore. Every client (host included) is subscribed via snapshot listener, sees the change, and navigates reactively. This means:
- No race conditions
- No "host started without me" bugs
- Late joiners who reconnect mid-race see the right screen automatically

**Room codes are server-generated.** Clients call a Cloud Function. The function generates a 6-char code excluding `0/O/1/I/L` (to avoid verbal confusion when sharing), checks Firestore for collision, retries up to 5 times. Never let clients pick their own code — they will collide or be predictable.

**The host is just a regular player with extra permissions.** The `hostId` field on the room doc determines who can start the race and kick players. If the host disconnects mid-race, the race continues (other players are unaffected). If the host disconnects in the lobby, after 30 seconds the next-joined player is auto-promoted by a Cloud Function.

**Per-tap writes go to RTDB, not Firestore.** During the race, each player's progress (0.0 to 1.0) and current move count update on every arrow tap. That's ~30 writes per player per race × 10 players = 300 writes per race. In Firestore that's expensive; in RTDB it's negligible.

**Finish detection is dual-pathed.** When a player clears their board, the client writes `finishTimeMs` to their player slot in the Firestore room doc (durable). It also keeps writing to RTDB until the player leaves the screen (live). The Cloud Function watches the Firestore room doc; when all players have a `finishTimeMs` OR after a 90-second timeout, it computes final rankings and flips state to `finished`.

---

## 6. Ranked Matchmaking Flow

Different from rooms because there's no shared code — pairing is done by a Cloud Function watching the queue.

```
Player A         Player B         Firestore        Cloud Function
 │                 │                  │                │
 │── enter queue ────────────────────────────────────▶ │ CF.findMatch
 │                 │                  │                │ writes to rankedQueue/{uid}
 │                 │                  │                │
 │                 │── enter queue ───────────────────▶│
 │                 │                  │                │
 │                 │                  │                │ CF finds pair within
 │                 │                  │                │ ELO band ±100
 │                 │                  │                │ widens to ±200 after 5s
 │                 │                  │                │ widens to ±400 after 10s
 │                 │                  │                │
 │                 │                  │ ◀─── create ───│ rankedMatches/{matchId}
 │                 │                  │                │ removes both from queue
 │                 │                  │                │
 │ ◀── snapshot: match created ──────│                │
 │                 │ ◀── snapshot ────│                │
 │ navigate to     │ navigate to      │                │
 │ ranked race     │ ranked race      │                │
 │ (same seed)     │ (same seed)      │                │
 │                 │                  │                │
 │── finish first ───────────────────────────────────▶│ CF.submitResult
 │                 │                  │                │ stores p1FinishMs
 │                 │                  │                │
 │                 │── finish second ─────────────────▶│ CF.submitResult
 │                 │                  │                │
 │                 │                  │                │ TRANSACTION:
 │                 │                  │                │ • compute winner
 │                 │                  │                │ • calc ELO delta (K=32)
 │                 │                  │                │ • update both users
 │                 │                  │                │ • mark match finished
 │                 │                  │                │
 │                 │                  │ ◀── updated ───│
 │                 │                  │                │
 │ ◀── snapshot: ELO updated ────────│                │
 │                 │ ◀── snapshot ────│                │
 │ show result     │ show result      │                │
 │ +24 ELO         │ -24 ELO          │                │
```

### Critical design points

**Pairing happens server-side.** If clients matched themselves, two players could collude to dump ELO or feed each other wins. The CF is the single source of truth.

**ELO band widens over time.** Starts at ±100. After 5 seconds, ±200. After 10 seconds, ±400. After 20 seconds, fall back to "any opponent in queue." Prevents long queue times for high/low ELO players.

**Match doc snapshots both ELOs at creation.** Stored as `player1Elo`, `player2Elo` on the match doc. The ELO calculation uses these snapshots, not the live values, so the math can't be replayed against changed ratings.

**ELO update is in a Firestore transaction.** Both users' `elo` fields update or neither does. No conjured rating points.

**Disconnect handling.** If a player disconnects mid-race, the CF gives them 10 seconds grace period (checked via RTDB presence). If they reconnect, race continues. If not, they're marked as forfeit, opponent wins by default.

### ELO formula

```dart
double expectedScore(int myElo, int opponentElo) {
  return 1.0 / (1.0 + math.pow(10, (opponentElo - myElo) / 400));
}

int newElo(int currentElo, double actualScore, double expected) {
  const k = 32;
  return (currentElo + k * (actualScore - expected)).round();
}

// actualScore: 1.0 win, 0.5 draw, 0.0 loss
```

---

## 7. Room State Machine

A room doc transitions through 4 states. State transitions are the *only* way to drive navigation across clients.

```
                  ┌──────────┐
                  │  LOBBY   │  ◀── room created, host + joiners gather
                  └────┬─────┘
                       │
                       │ host taps "start race"
                       │ (only host can trigger)
                       ▼
                  ┌──────────┐
              ┌───│  RACING  │  ◀── all players see puzzle, tap arrows
              │   └────┬─────┘
              │        │
              │        │ all players finished
              │        │ OR 90s timeout
              │        ▼
              │   ┌──────────┐
              │   │ FINISHED │  ◀── CF computed rankings
              │   └────┬─────┘
              │        │
              │        │ host taps "play again"
              │        │ (new puzzleSeed, reset slots)
              │        │
              │        └──────────┐
              │                   ▼
              │              (back to LOBBY)
              │
              │ TTL reached (24h)
              │ OR all players left
              ▼
         ┌──────────┐
         │ DELETED  │  ◀── CF cleanupStaleRooms runs hourly
         └──────────┘
```

### State invariants

| State | What's allowed | What's not |
|---|---|---|
| `lobby` | Players can join/leave, host can kick, host can start | No progress writes |
| `racing` | Progress writes to RTDB, finishTime writes to Firestore | No new players, no kick |
| `finished` | View results, host can restart | No progress writes |
| `deleted` | Nothing — doc gone | — |

Enforced by Firestore security rules. Client cannot transition `lobby → finished` directly; only Cloud Functions can write the `finished` state.

---

## 8. Firestore vs RTDB — Data Placement Rules

The single most important rule: **if losing it would make a user angry, it goes in Firestore. Otherwise RTDB.**

| Data | Goes in | Why |
|---|---|---|
| User profile, coins, ELO, XP | Firestore | Durable, queryable, must never be lost |
| Room metadata (code, host, players, state) | Firestore | Durable, snapshot listeners drive navigation |
| Match results, leaderboard | Firestore | Queryable (`orderBy('elo', descending: true)`) |
| Level definitions, cosmetics catalog | Firestore | Static, cached locally via Hive |
| **Live race progress (per-tap)** | RTDB | High-frequency, ephemeral, regenerable |
| **Live player presence (online/offline)** | RTDB | Built-in `.info/connected` primitive |
| **Live cursor positions (future feature)** | RTDB | High-frequency |
| Matchmaking queue | Firestore | Cloud Functions need to query/filter |

### Why this matters financially

Firestore charges per document read/write. RTDB charges per GB stored + downloaded.

A 10-player room racing for 60 seconds with ~30 taps each = **300 progress updates**. In Firestore that's 300 writes + 300 × 9 = 2,700 reads (every other player sees each update). In RTDB it's negligible bandwidth.

For a game targeting 10,000 concurrent rooms, the difference is **thousands of dollars per month**.

### Implementation pattern

```dart
class FirestoreRoomDataSource {
  // Firestore: durable room metadata
  Stream<RoomDto> watchRoom(String code) => ...;
  Future<void> updateState(String code, String state) => ...;
}

class RtdbRoomDataSource {
  // RTDB: live progress
  Stream<Map<String, double>> watchProgress(String code) => ...;
  Future<void> updateMyProgress(String code, double progress) => ...;
}

class RoomRepositoryImpl implements RoomRepository {
  final FirestoreRoomDataSource _firestore;
  final RtdbRoomDataSource _rtdb;

  // Combines both sources into single domain stream
  Stream<Either<Failure, RoomWithProgress>> watchRoomWithProgress(String code) =>
    Rx.combineLatest2(
      _firestore.watchRoom(code),
      _rtdb.watchProgress(code),
      (room, progress) => /* merge into RoomWithProgress entity */,
    );
}
```

---

## 9. Authentication Flow

Google Sign-In primary, Sign in with Apple required on iOS. No anonymous, no email/password.

```
┌──────────────────────────────┐
│  App launches                │
│  bootstrap.dart              │
└────────────┬─────────────────┘
             │
             │ check FirebaseAuth.currentUser
             ▼
        ┌────────┐
        │  null  │──────────┐
        └────────┘          │
             │              │ already signed in
             │ not signed   ▼
             │ in     ┌──────────────────┐
             │        │  Go to home      │
             │        │  load user doc   │
             │        └──────────────────┘
             ▼
┌──────────────────────────────┐
│  Sign-in screen              │
│  show Google button          │
│  show Apple button (iOS only)│
└────────────┬─────────────────┘
             │
             │ user taps Google
             ▼
┌──────────────────────────────┐
│  google_sign_in package      │
│  → OAuth flow                │
│  → returns idToken           │
└────────────┬─────────────────┘
             │
             ▼
┌──────────────────────────────┐
│  FirebaseAuth                │
│  .signInWithCredential(...)  │
│  → returns User w/ uid       │
└────────────┬─────────────────┘
             │
             ▼
┌──────────────────────────────┐
│  Check Firestore             │
│  users/{uid} exists?         │
└────────────┬─────────────────┘
             │
   ┌─────────┴──────────┐
   │ no                 │ yes
   ▼                    ▼
┌─────────────┐  ┌──────────────┐
│ Create user │  │ Update       │
│ doc with    │  │ lastSeenAt   │
│ defaults    │  │              │
│ elo=1200    │  │              │
│ coins=100   │  │              │
└──────┬──────┘  └──────┬───────┘
       │                │
       └────────┬───────┘
                │
                ▼
       ┌────────────────┐
       │  Go to home    │
       └────────────────┘
```

### Bootstrap behavior

`bootstrap.dart` runs before `runApp()`:

```dart
Future<void> bootstrap() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  await Hive.initFlutter();
  FlutterError.onError = FirebaseCrashlytics.instance.recordFlutterFatalError;
  PlatformDispatcher.instance.onError = (error, stack) {
    FirebaseCrashlytics.instance.recordError(error, stack, fatal: true);
    return true;
  };
}
```

### Router auth guard

```dart
GoRouter(
  initialLocation: '/splash',
  redirect: (ctx, state) {
    final user = FirebaseAuth.instance.currentUser;
    final atAuth = state.matchedLocation == '/sign-in';
    final atSplash = state.matchedLocation == '/splash';

    if (user == null && !atAuth && !atSplash) return '/sign-in';
    if (user != null && atAuth) return '/home';
    return null;
  },
  refreshListenable: GoRouterRefreshStream(
    FirebaseAuth.instance.authStateChanges(),
  ),
  routes: [...],
);
```

### Account deletion

Required by both App Store and Play Store. Profile screen has a "Delete account" option that:
1. Reauthenticates the user (required by Firebase for sensitive operations)
2. Calls a Cloud Function `deleteUserAccount`
3. The CF deletes: user doc, levelProgress subcollection, removes from rankedQueue, scrubs displayName from completed match docs (replaces with "deleted user")
4. The CF deletes the Firebase Auth user
5. Client signs out and returns to sign-in screen

---

## 10. Coin & XP Reward Pipeline

Coins and XP are never written by clients. All rewards go through Cloud Functions for cheat-prevention.

```
┌────────────────────────────────┐
│  Player completes a level      │
└────────────┬───────────────────┘
             │
             │ client calls
             ▼
┌────────────────────────────────┐
│  CF.awardSoloCompletion        │
│  callable function             │
│  args: {levelId, timeMs, moves}│
└────────────┬───────────────────┘
             │
             ▼
┌────────────────────────────────┐
│  CF validates:                 │
│  • level exists                │
│  • not already completed today │
│    (daily cap: 500 coins)      │
│  • time is plausible           │
│    (> level.minTime)           │
└────────────┬───────────────────┘
             │
             ▼
┌────────────────────────────────┐
│  Firestore transaction:        │
│  • users/{uid} +coins +xp      │
│  • users/{uid}/levelProgress   │
│    /{levelId} updated          │
│  • check level-up threshold    │
│  • update streak               │
└────────────┬───────────────────┘
             │
             ▼
┌────────────────────────────────┐
│  Return: {coinsAwarded, xpGained, │
│  newLevel?, newStreak}         │
└────────────┬───────────────────┘
             │
             ▼
┌────────────────────────────────┐
│  Client shows reward animation │
└────────────────────────────────┘
```

### Reward rules

| Source | Coins | XP | Cap |
|---|---|---|---|
| Solo level complete (first time) | 20 | 50 | 500 coins/day |
| Solo level replay (better time) | 5 | 10 | included in daily cap |
| Ranked win | 50 | 100 | uncapped |
| Ranked loss | 10 | 25 | uncapped |
| Ranked draw | 25 | 50 | uncapped |
| Daily puzzle complete | 100 | 200 | once per day |
| 7-day streak milestone | 250 | 500 | one-time bonus per streak |
| Friend room participation | 5 | 10 | per race, max 20 races/day |

Friend rooms give minimal rewards to prevent farming with alt accounts.

---

## 11. Error Handling Strategy

Errors flow through the system as typed `Failure` instances, never as thrown exceptions across layer boundaries.

```
Firebase SDK exception
        │
        ▼
Data source catches
        │
        ▼
Repository maps to Failure
        │
        ▼
Use case returns Either<Failure, T>
        │
        ▼
ViewModel maps to error UI state
        │
        ▼
Widget shows error UI
```

### Failure hierarchy

```dart
@freezed
sealed class Failure with _$Failure {
  const factory Failure.network({String? message}) = NetworkFailure;
  const factory Failure.notFound({required String what}) = NotFoundFailure;
  const factory Failure.permissionDenied({String? message}) = PermissionFailure;
  const factory Failure.alreadyExists({required String what}) = AlreadyExistsFailure;
  const factory Failure.invalidInput({required String reason}) = InvalidInputFailure;
  const factory Failure.serverError({String? message}) = ServerFailure;
  const factory Failure.unknown({Object? cause, StackTrace? stack}) = UnknownFailure;
}

extension FailureMessage on Failure {
  String get userMessage => switch (this) {
    NetworkFailure() => "No internet connection. Check your network.",
    NotFoundFailure(what: final w) => "Couldn't find $w.",
    PermissionFailure() => "You don't have permission to do this.",
    AlreadyExistsFailure(what: final w) => "$w already exists.",
    InvalidInputFailure(reason: final r) => r,
    ServerFailure() => "Something went wrong on our end. Try again.",
    UnknownFailure() => "Unexpected error. Try again.",
  };
}
```

### Mapping Firebase exceptions

```dart
class _ErrorMapper {
  Failure map(Object error) {
    if (error is FirebaseException) {
      return switch (error.code) {
        'unavailable' || 'deadline-exceeded' => const Failure.network(),
        'not-found' => const Failure.notFound(what: 'document'),
        'permission-denied' => const Failure.permissionDenied(),
        'already-exists' => const Failure.alreadyExists(what: 'item'),
        'invalid-argument' => Failure.invalidInput(reason: error.message ?? 'Bad input'),
        _ => Failure.serverError(message: error.message),
      };
    }
    return Failure.unknown(cause: error);
  }
}
```

### What happens to unhandled errors

Anything not caught at the repository layer bubbles up to `FlutterError.onError` and `PlatformDispatcher.instance.onError`, both wired to Crashlytics in `bootstrap.dart`. The user sees a generic error screen; the error is logged for fix.

---

## 12. Offline & Reconnection Behavior

| Scenario | Behavior |
|---|---|
| App launches with no internet | Solo mode works (cached levels in Hive). Multiplayer modes show "no connection" state. |
| User loses connection mid-solo | Game continues. Progress saves locally. Syncs on reconnect. |
| User loses connection mid-ranked | 10-second grace via RTDB presence. Reconnect → race continues. Timeout → forfeit, opponent wins. |
| User loses connection mid-room | Same 10-second grace. If host disconnects in racing state, race continues without them. |
| User backgrounds the app mid-race | iOS suspends; counts as disconnect. Android pauses; counts as disconnect after 10s. |
| User force-quits and reopens during race | Router redirects to active race screen based on Firestore room state. Progress resumes. |

### Solo offline persistence

```dart
// Levels are cached in Hive on first launch (small static asset)
final levelBox = await Hive.openBox<LevelDto>('levels');

// Progress writes happen optimistically to local Hive, queued for sync
class ProgressRepositoryImpl {
  Future<Result<void>> markLevelComplete(...) async {
    await _localBox.put(levelId, progressDto); // immediate
    _syncQueue.enqueue(() => _firestore.set(...)); // background
  }
}
```

### Firestore offline persistence

Firestore's offline mode is enabled by default on mobile. Snapshot listeners continue firing with locally-cached data when offline, and writes are queued for retry. We rely on this for read-heavy paths (user profile, leaderboard recent view).

---

## 13. Security Boundaries

### What the client CAN do

- Read its own user doc and any other user doc (for leaderboards, room player lists)
- Create rooms, join rooms (write to its own player slot only)
- Update its own `displayName`, `photoUrl`, `equipped` cosmetic
- Read all levels, cosmetics
- Add itself to/remove itself from ranked queue
- Write its own live progress to RTDB

### What the client CANNOT do

- Modify `coins`, `elo`, `xp`, `rankedWins`, `rankedLosses` on any user doc (CF only)
- Write to `rankedMatches/*` (CF only)
- Delete other players' room slots (host's CF call only)
- Transition room state to `finished` (CF only)
- Write to other users' live progress in RTDB

### Enforcement layers

```
Layer 1: Client-side validation (UX only — never trusted)
         ↓
Layer 2: Firestore security rules (most operations stop here)
         ↓
Layer 3: Cloud Function validation (privileged writes)
         ↓
Layer 4: Firestore transactions (atomicity for ELO, coins)
```

### Sample rules

See full rules in `ARROWKNOT_PLAN.md` §5. Key invariant:

```javascript
// Users can update their own doc EXCEPT privileged fields
match /users/{uid} {
  allow update: if request.auth.uid == uid
    && !request.resource.data.diff(resource.data).affectedKeys()
        .hasAny(['coins', 'elo', 'xp', 'level', 'rankedWins', 'rankedLosses']);
}
```

If a malicious client tries to inflate their coins client-side, the write is rejected by Firestore. Period.

---

## 14. Performance Targets

| Metric | Target | Why |
|---|---|---|
| Cold start to splash visible | < 800ms | Industry benchmark for casual games |
| Splash to home (signed in) | < 1.5s | Includes Firestore user doc fetch |
| Sign-in to home (new user) | < 3s | Includes OAuth flow + user doc creation |
| Room create → code visible | < 1s | Cloud Function cold start budget |
| Room join → lobby visible | < 800ms | Just a Firestore write + snapshot |
| Tap arrow → animation start | < 16ms | One frame at 60fps |
| Live progress update latency | < 200ms p95 | RTDB regional latency |
| Ranked match found (avg) | < 8s | Depends on player base size |
| Frame rate during race | 60fps minimum | Casual game expectation |
| APK size | < 30MB | India market constraint |

### Monitoring

- **Crashlytics** — crash-free sessions target: 99.5%
- **Performance Monitoring** — automatic for app start, screen rendering, HTTP requests
- **Custom traces** — wrap puzzle generation, matchmaking call, room create

```dart
final trace = FirebasePerformance.instance.newTrace('matchmaking_call');
await trace.start();
try {
  await findMatch();
} finally {
  await trace.stop();
}
```

---

## Appendix: Glossary

| Term | Meaning |
|---|---|
| ELO | Skill rating used in ranked 1v1. Starts at 1200. K-factor 32. |
| Room code | 6-character alphanumeric string identifying a friend room |
| Puzzle seed | Deterministic input to `PuzzleGenerator`. Same seed → same board across devices. |
| ViewModel | Riverpod Notifier holding immutable UI state for one screen |
| Use case | Single-method callable class encapsulating one business operation |
| DTO | Data Transfer Object — JSON-shaped mirror of a Firestore doc |
| Entity | Pure domain object, framework-agnostic |
| Repository | Abstract interface (domain) + impl (data) for data access |
| Failure | Typed error union returned via `Either<Failure, T>` |
| Result | `typedef Result<T> = Either<Failure, T>` |

— END OF LLD —