# The cast

Spark the fox is the only mascot and avatar. Everybody else belongs to a kingdom.

| Kingdom | Realm Master | Friends |
|---|---|---|
| Everywhere | | Spark (nine poses), Spark the Wizard |
| Emerald | Oakheart | Petal, Nova |
| Crystal | Glacira | Skye |
| Celestial | Astrion | Pip, Hoot |

## Where they are

- **Home:** Spark. A touch makes him crouch, leap, land and cheer; the next one casts a star; the next one rolls about laughing.
- **Play:** Spark in the ring of the top bar answers every turn. Under the board a friend of the kingdom lives along; on levels 10, 20, 30 and so on its master stands there with the heart bar.
- **Level card:** Spark with the friends of the kingdom, or the master.
- **Map:** Spark walks the road, friends wait beside it, masters stand on the last levels.
- **Collections, Companions:** all ten. A touch brings one close, alive.
- **Inbox:** Hoot. **Quests:** Nova. **First guide:** Spark the Wizard. **Profile:** Spark.
- The winning and losing panels keep the owner's approved paintings of the fox.

## How they live

- `Cast.swift`: who is who, which pose goes with which doing, and the physics of everything in the air (weight, drag, wind, flutter, bounce, and the whirl round a casting hand).
- `CastRigs.swift`: the joints of all 35 poses. `CastPlaces.swift`: sizes and feet, written by `Tools/Assets/realm_kit/cast/post.py`.
- `CastScene.swift`: bends each pose in its own mesh, melts one pose into the next, blinks, breathes, follows with springs, throws leaves, crystals, snow, stars, petals and fire.
- `CastTests.swift` checks that no pose ever folds and that the air behaves.
- With Reduce Motion everybody stands still.
