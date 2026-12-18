# Physical-device animation and performance profiling

## What is implemented

The SpriteKit renderer retains static board geometry and keyed gem/blocker nodes, preserves gem identity through gravity/refill, and reconciles to the authoritative GameCore state after interruption and resize. These are architectural improvements, not measured performance claims.

## Device matrix

Profile physical iPhone 17, 17e, 18 Pro and 18 Pro Max on the release configuration. Record model identifier, iOS build, app build SHA, battery state, thermal state, Low Power Mode and accessibility Reduce Motion setting. Simulators are useful for correctness but cannot certify GPU, thermal, memory or battery behaviour.

## Instruments sessions

Use Xcode Instruments:
- **Animation Hitches** / Core Animation: capture frame pacing during swaps, large clears, cascades, blocker destruction, shuffle and result transitions.
- **Time Profiler**: identify CPU hotspots in event application, node lookup, texture work and SwiftUI updates.
- **Allocations + Leaks**: compare heap growth and transient allocation churn over a 20-minute session.
- **Metal System Trace** where available: inspect GPU command duration, render passes and texture pressure.
- **Energy Log**: compare idle, normal play and repeated large-cascade workloads.
- **Points of Interest / signposts**: annotate turn start, event queue drain, animation settlement and recovery when instrumentation is added.

## Repeatable workload

For each device and configuration:
1. Cold launch and idle for 60 seconds.
2. Perform 50 ordinary swaps.
3. Perform 20 large-clear / multi-cascade turns from deterministic seeded fixtures.
4. Trigger all three boosters at least ten times each.
5. Resize/rotate where supported, background/foreground ten times, and repeat while Reduce Motion is enabled.
6. Play continuously for 20 minutes and capture thermal and memory trends.

Use the same seeded fixtures and build SHA across devices. Record p50/p95/p99 frame duration, hitch count, peak/steady memory, SpriteKit node count, animation settlement duration, CPU/GPU utilization and thermal state. Include raw Instruments traces with the report.

## Initial review thresholds

These are engineering targets, not current measured results:
- 60 Hz devices: p95 frame duration no more than 16.7 ms during ordinary play; investigate any repeated frame over 33 ms.
- No unbounded growth in gem, blocker, particle or action nodes over repeated turns.
- No stale animation callbacks after interruption, scene resize or app backgrounding.
- The rendered board must match the authoritative engine snapshot after every recovery.
- Reduce Motion must avoid continuous decorative pulses and use short, non-essential motion alternatives.

## Gate status

**Not performed:** physical-device traces, thermal soak, battery measurement, GPU analysis and real-world animation acceptance. A developer with the four physical devices must run the above matrix and attach the evidence before any performance certification. CI simulator success does not satisfy this gate.
