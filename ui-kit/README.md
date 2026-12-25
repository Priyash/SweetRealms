# SweetRealms UI kit (React + Tailwind)

A clickable version of every screen in the reference pictures. It is a design prototype beside the iOS game; the Swift app is not changed by it.

    npm install
    npm run dev      # work on it
    npm run build    # dist/ is a static page

- `src/kit` components: `GlossyButton`, `RoundButton`, `ResourcePill`, `RibbonPanel`, `Ribbon`, `StarRating`, `Medallion`, `MilestoneTrack`, `ProgressBar`, `CreamCard`, `BestValue`, `Count`, `Toggle`
- `src/fx` particle world and the bending-mesh characters
- `src/game` match-three rules and board drawing
- `src/screens` Home, Atlas, Play, Win and Lose, Shop, Collections, Events, style guide
- `src/state.tsx` the dummy player: change coins, lives, level or stock in `initialState`

Gems and rupee prices exist only here because the pictures show them. Nothing is charged.

## Art

`public/art` holds layers separated from the owner's reference pictures: enlarged four times with a neural upscaler, cut out, and cleared of baked lettering so all text is live. They are sharp at phone size but are not 4K masters. Gel candies, ice and crates are rendered by `Tools/Assets/gel_pieces.py`; map paintings, coins, turning jewels and the dragon come from the iOS asset catalogue. The scripts used are in `Tools/Assets/ui_kit_layers`.
