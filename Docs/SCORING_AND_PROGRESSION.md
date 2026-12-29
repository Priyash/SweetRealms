# Scoring, stars and progression

## Points

| What happens | Points |
|---|---|
| A jewel is cleared | 60 |
| Second, third, fourth wave of a cascade | 60 times 2, 3, 4 for each jewel |
| A held jewel is freed | 120 |
| Heartlight Overdrive | everything counts two to four times while it lasts |
| Moves left when the level is won | each fires a power on the board and scores with it |

## Stars

Meeting every goal is one star. There are two ways to earn more, and the better one counts:

- **Finish early:** win with moves to spare.
- **Finish beautifully:** reach a high score, whatever is left.

Both limits are measured for each level by letting simulated players win it hundreds of times (`LevelForge stars`). About eight in ten of those wins reach at least two stars, and four in ten reach three. Careful play earns more than average play on nearly every level.

Extra moves, whether bought or given as help, win a level but never add a star. Stars cannot be bought.

The card before a level says what three stars take. The win screen says what was missing.

## Coins for a win

| | Coins |
|---|---|
| First win | 1,600 |
| Each star earned for the first time | 300 |
| Last level of a realm, first win | 4,000 more |
| Winning a level again | 200 |

## Diamonds

The rarer currency. They come from star chests and the seventh daily treasure, or from the shop.

| Use | Diamonds |
|---|---|
| Full hearts | 120 |
| Three hours of endless lives | 250 |
| Anything priced in coins, when coins run short | 1 for every 60 coins |

Coins always pay first. While lives are endless, losing or restarting costs none, and bought time is added to time still running. Every coin amount in the game was multiplied by 20 at once, prices and rewards alike, so the balance is what it was.

## Levels

A hundred and fifty designed levels: three journeys of fifty along the same road through the five kingdoms. After level 150 the levels go on with changed colours and rising difficulty. See [LEVEL_SYSTEM.md](LEVEL_SYSTEM.md).

## Reasons to come back

| | How it works |
|---|---|
| Something new | A new obstacle or idea about every five levels up to level 62; the win screen announces it |
| Star chests | Every 20 stars: coins, 15 diamonds and a pack of boosters, waiting in the Inbox |
| Winning streak | Three, six and nine first wins in a row leave power-ups on the next board. A loss costs one step, not the whole run. The level card says how long the streak is, when the next gift comes, and marks the gifts already on the board |
| Welcome back | After three days away three Hammers and full hearts wait in the Inbox; after two weeks five Line Blasters. Nothing is lost meanwhile |
| Daily treasure | Seven growing gifts; the seventh adds 20 diamonds. A missed day changes nothing: the next gift waits |
| Quests, events, collections | As before |
| Letters | The Inbox writes its own mail, without a server: a finished quest or event prize that nobody collected in time, and the receipt of every purchase. A prize letter never runs out; receipts stay sixty days |
| Paid once | Each daily treasure, spin, quest and event run is remembered by name and date (`PaidOnce`), so a double tap, a restart or a changed clock cannot pay it twice, and a clock that was set back cannot keep hearts away |
| Full bag | The shop fills the bag up to 99 of a kind. What was won or paid for always fits on top |
| Coins in a level | A booster that works at once and would cost coins asks first; the second tap buys it. An aimed one is paid when the jewel is chosen |
| Power gems | Made on the board. Lightning, Color Bomb and Star can also be bought on the level card, with coins or, when those run short, with diamonds |

| Long celebrations | A tap on the board plays them two and a half times as fast, from 2.5 seconds on. Nothing is left out |

### What the shop says by itself

`ShopAdvice` in `PlayerCare.swift` picks at most one line, shown only inside the shop:

1. Out of hearts and a free one is five minutes away or less: it says so.
2. Enough diamonds for full hearts: it points there, because nothing has to be paid.
3. Out of hearts three times in a week: the Royal Pass and its eight hearts.
4. Otherwise the Life Elixir, always with the time until the next free heart.
5. Five days played in a week: the pass and its double coins, once a fortnight at most.

After the last move the offer of five more says whether they are likely to be enough, worked out from what each move has brought so far. When they are not, the button stops glowing.

It never appears over the game, counts nothing down, invents no discount and does not get louder when somebody keeps losing. What it knows (days played, times the hearts ran out) stays on the phone.

These reward playing. None of them punishes staying away, hides the odds or hurries the player with a countdown. That is deliberate: players who feel good about a session come back, and App Review and parents look at the rest.

## Signing in

There is no account and no password. Game Center signs the player in with Apple and brings leaderboards (stars, score, levels) and achievements. iCloud carries progress to a new iPhone; coins, diamonds and boosters arrive there once. Both are optional and both need the paid developer membership, so the Debug and Play versions run without them.
