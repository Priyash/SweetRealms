# The cast

Spark the fox is the only mascot and avatar. Everybody else belongs to a kingdom.

| Kingdom | Realm Master | Friends |
|---|---|---|
| Everywhere | | Spark (nine poses), Spark the Wizard |
| Emerald | Oakheart | Petal, Nova |
| Crystal | Glacira | Skye |
| Celestial | Astrion | Pip, Hoot |
| Sapphire Reef | Coralyn, a seahorse | none yet: friends from the other kingdoms come along |
| Emberpeak | Ignar, a red dragon | none yet |

## Where they are

- **Home:** Spark. A touch makes him crouch, leap, land and cheer; the next one casts a star; the next one rolls about laughing.
- **Play:** Spark in the ring of the top bar answers every turn. Under the board a friend of the kingdom lives along; on levels 10, 20, 30 and so on its master stands there with the heart bar.
- **Level card:** Spark with the friends of the kingdom, or the master.
- **Map:** Spark walks the road, friends wait beside it, masters stand on the last levels.
- **Collections, Companions:** all ten. A touch brings one close, alive.
- **Inbox:** Hoot. **Quests:** Nova. **First guide:** Spark the Wizard. **Profile:** Spark.
- The winning and losing panels keep the owner's approved paintings of the fox.

## How they live

Every painting is cut into parts on bones: head, body, tail, wings, arms, cloak, hair, pack. What a part hides is painted on underneath, so nothing tears when it moves.

- `Tools/Assets/realm_kit/cast/skeleton.py`: outlines, bones and matching points of all 33 poses, measured on the owner's sheets. `parts.py --write` cuts the parts, paints the closed eyelids and the edge light, and writes `CastPoses.swift`. `light.py` makes the white light textures.
- `CastSkeleton.swift`: bends every part along its bone, turns the head like a round thing, squashes and stretches the body without changing its volume, and turns one painting into the next joint by joint (a limb swings, it does not fade).
- `CastMotion.swift`: the acting. Six stages: **idle** (breath, blink, float; loops after 4 seconds), **anticipation**, **action**, **impact**, **celebration**, **recovery**.
- `CastMagic.swift`: everything in the air, in its own layers behind and before the figure: ribbons, shockwaves, rays, flares, dust, shards, sparks, flame.
- `CastScene.swift`: `CastNode` puts it together. Springs on every bone make tails, ears, hair and cloth follow late.
- `CastTests.swift`: rest is exactly the painting, paintings meet joint by joint, the idle loops, every doing winds up and comes home without a jump, bones never break.
- With Reduce Motion everybody stands still.

The whole uncut poses are in `Art/Cast/Whole`.
