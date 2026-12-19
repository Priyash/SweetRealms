# Event-driven gameplay and animation feel

## Goal

Keep GameCore authoritative while making every visible turn phase explicit, deterministic and independently animatable. A valid move is not considered visually complete until the terminal event has settled; interruption always reconciles directly to the already-committed engine state.

## Event contract

A valid swap begins with `swapCommitted`, followed by one or more cascade groups. Each cascade emits:

1. `cascadeStarted` with the seed coordinates and immutable board snapshot.
2. `specialActivated` when row, column, bomb or prism powers participate. The payload records the exact cell and power, including a prism before its colour transformation.
3. `blockersDamaged` when blocker hit points change, including previous and remaining HP (zero means broken).
4. `matchCleared` with the complete expanded clear set.
5. `gemsFell` with stable gem identity and from/to coordinates after segmented gravity.
6. `gemsSpawned` with identity, kind, power and destination for newly allocated gems.
7. `boardRefilled` as a compatibility marker for consumers migrating from the original two-checkpoint contract.
8. `boardRecovered` only when final playability recovery moves existing gems to a stable playable arrangement.

The stream ends with `turnCompleted`. Booster-driven turns omit `swapCommitted`; invalid swaps emit no committed-turn events. Event order and seeded snapshots are deterministic. Set-valued coordinates are semantic sets; consumers must not infer visual order from their iteration order.

## Renderer responsibilities

- SpriteKit consumes events sequentially; it never mutates GameCore or treats a rendered snapshot as authoritative.
- Existing gem nodes are reconciled by immutable identity. Fall and spawn checkpoints are separate so survivors move before new gems enter.
- Special activation and blocker hit feedback use the event payload rather than re-deriving gameplay rules in the renderer. Prism/special sounds, blocker-hit/break audio and lightweight haptics are synchronized to their phases; broken ice emits a short shard burst.
- Input remains locked through the terminal event. Every callback is guarded by the animation generation so cancellation cannot unlock or replay a stale turn.
- Reduce Motion shortens or removes travel and decorative pulses while preserving the same semantic phase order.
- Backgrounding, foregrounding and size changes cancel transient actions and redraw the authoritative final board.

## Regression evidence

GameCore tests verify:
- swap/cascade/clear/fall/spawn/refill/terminal ordering for every cascade;
- special activation identity and power, including prism transformation;
- blocker HP deltas and break semantics;
- survivor movement identity and spawned-gem identity at their exact snapshots;
- deterministic event streams for equal seeds and save/restore;
- existing cascade cutoff, playable-board recovery and 30-level campaign invariants.

Simulator UI tests remain required for touch/VoiceOver input lock, rapid repeated input, app interruption during animation, Reduce Motion and terminal recovery. Physical iPhone profiling is still required before making frame-time, thermal or battery claims.

## Acceptance gates

- No event consumer can mutate the engine snapshot.
- No stale generation callback advances a cancelled queue.
- Input unlocks exactly once, after `turnCompleted`.
- A foreground recovery renders the final board without replaying intermediate events.
- Standard and Reduce Motion paths end on identical board, blocker and wallet state.


## Player satisfaction presentation layer

The renderer adds short, bounded match sparks and one replaceable callout per clear beat (match quality or cascade tier). Cascade audio/haptics are emitted at the cascade-start event, while match-size chimes remain attached to the clear event so a chain does not double-play the same cue. Clear sparks and blocker shards share a 72-node transient-effect ceiling; clear bursts are action-driven rather than physics-body-driven to reduce per-turn simulation work. Reduce Motion suppresses decorative particle travel while retaining text/state feedback and event order.

The terminal UI presents the earned star result, transparent coin reward, named restoration milestone when reached, and an optional system share action. Persistent per-level best stars and landmark restoration derive from campaign progress, not transient animation state.
