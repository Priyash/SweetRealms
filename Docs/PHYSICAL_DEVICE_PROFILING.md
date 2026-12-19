# Physical-device animation and performance profiling

## Implemented architecture (not a performance certification)

SpriteKit retains static board geometry and keyed gem/blocker nodes, preserves gem identity through gravity/refill, and reconciles to authoritative GameCore state after interruption and resize. These are architectural improvements, not measured performance claims.

## CI microbenchmarks

GameCore CI now records deterministic XCTest performance baselines for legal-move enumeration, seeded turn resolution and playable-board shuffle/recovery. These are engine-only simulator baselines; they do not measure SpriteKit frame pacing, GPU, thermal or battery behaviour.

## Device matrix

Profile physical iPhone 17, 17e, 18 Pro and 18 Pro Max on release configuration. Record model identifier, iOS build, app build SHA, battery state, thermal state, Low Power Mode and Reduce Motion setting. Simulators cannot certify GPU, thermal, memory or battery behaviour.

## Instruments sessions

- Animation Hitches / Core Animation: frame pacing during swaps, large clears, cascades, blocker destruction, shuffle and result transitions.
- Time Profiler: CPU hotspots in event application, node lookup, texture work and SwiftUI updates.
- Allocations + Leaks: heap growth and transient allocation churn over a 20-minute session.
- Metal System Trace: GPU command duration, render passes and texture pressure.
- Energy Log: idle, normal play and repeated large-cascade workloads.
- Points of Interest/signposts: annotate turn start, event queue drain, animation settlement and recovery when instrumentation is added.

## Repeatable workload

1. Cold launch and idle for 60 seconds.
2. Perform 50 ordinary swaps.
3. Perform 20 large-clear/multi-cascade turns from deterministic fixtures.
4. Trigger all three boosters at least ten times each.
5. Resize/rotate where supported, background/foreground ten times, and repeat with Reduce Motion enabled.
6. Play continuously for 20 minutes and capture thermal and memory trends.

Record p50/p95/p99 frame duration, hitch count, peak/steady memory, SpriteKit node count, animation settlement duration, CPU/GPU utilization and thermal state. Include raw Instruments traces.

## Initial review thresholds (targets, not measured results)

- 60 Hz: p95 frame duration <=16.7 ms during ordinary play; investigate repeated frames >33 ms.
- No unbounded growth in gem, blocker, particle or action nodes.
- No stale animation callbacks after interruption, resize or backgrounding.
- Rendered board matches authoritative engine snapshot after every recovery.
- Reduce Motion avoids continuous decorative pulses.

Physical-device traces, thermal soak, battery measurement, GPU analysis and real-world animation acceptance have not been performed. A developer with the four devices must run this matrix before performance certification.
