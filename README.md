# roblox-chained-together

[![Status: in development](https://img.shields.io/badge/status-in%20development-E0773B)](#roadmap)
[![Roblox · Luau](https://img.shields.io/badge/Roblox-Luau-1E2A3A)](#how-it-will-work)
[![Co-op: up to 4](https://img.shields.io/badge/co--op-up%20to%204%20players-E0773B)](#chained-co-op)
[![Monetization: cosmetic only](https://img.shields.io/badge/monetization-cosmetic%20only-7FA7C9)](#two-promises)
[![License: all rights reserved](https://img.shields.io/badge/license-all%20rights%20reserved-7FA7C9)](LICENSE)

A Roblox climbing game about one enormous mountain and the friends you are **chained to** on the way up. Up to four players are linked by real physics chains with slack, tension and swing, so every jump is a negotiation: one bad leap can drag the whole team back down, and one good grab can save it. Climb alone and the chains come off.

The mountain is one continuous climb, from forgotten ruins at the bottom through jungles, factories, ice and fire, floating islands and finally places that should not exist. At the top waits the climber who reached the summit first and never came back down.

<p align="center">
  <img src="docs/img/loading-screen.jpg" alt="The loading screen: a painted snow-capped mountain at dusk across a still lake, a red torii gate standing in the water, cherry blossoms framing the corners. Centred over it are the words A CO-OP CLIMB, the title ASCENT, a gold chain ornament, the C.R.W.N. crown logo with the motto Champions Rise When Needed, a progress bar and a lore line reading One climber reached the summit. They never came back down." width="100%">
</p>

**In development: not playable yet.** The lobby and the loading screen are built; the climb itself is next. This page describes what is being built and gains screenshots and clips as each part ships. *ASCENT is a working title; the game's real name is still being decided.* Made by **C.R.W.N.** (*Champions Rise When Needed*).

## What it will be

| | Part | What it is |
|---|---|---|
| 1 | **One continuous climb** | No level select and no loading screens between worlds. Fifteen or more themed regions flow straight into each other, each one harder and longer than the last |
| 2 | **Parkour that grows with you** | Plain running and jumping at the start, then wall-runs, wall-jumps, slides, double jumps, air dashes, ropes, climbing, momentum jumps, gravity shifts and teleports, each introduced on its own before the mountain starts combining them |
| 3 | **Chained co-op** | Up to four players linked by physical chains, in their own private climb |
| 4 | **A story with a villain** | A fallen champion who controls the mountain, talks to you, and builds the obstacles in your way |
| 5 | **Speedrunning** | Solo and co-op leaderboards, friends rankings, ghost races, live races and personal bests |
| 6 | **Your look, your chain** | Trails, auras, outfits, emotes, victory poses and cosmetic chains, earned by climbing or bought, never stronger than the default |

## Chained co-op

The chain is the heart of the game, so it is built as a real physics system and not an animation.

- **Slack, tension and momentum.** A chain sags when you are close, pulls tight at full length, and carries swing from one player to the next.
- **Pulling, dragging and saving.** A falling teammate drags on you. If you hold on, you can haul them back up to a ledge.
- **Formations you choose:**

  | Formation | How it links |
  |---|---|
  | **Line** | Player 1 → Player 2 → Player 3 → Player 4 |
  | **Hub** | Everyone chained to one central anchor |
  | **Flexible** | Links rearrange to follow where everyone is standing |

  More formations can be added later without rewriting the physics.
- **Built for real connections.** Four-player simulation has to stay stable with lag, so network ownership, latency and collisions are part of the design from the first day.
- **Parties of up to four** form in a shared public lobby, then climb in their own private server.
- **Disconnects are not the end.** The others keep climbing, the missing player's progress is kept, and when they rejoin the chain links back up. If the party leader drops, leadership passes on.

## The climb

<p align="center"><i>Ancient ruins · jungles and waterfalls · factories and abandoned cities · frozen peaks · volcanoes · floating islands · impossible structures · celestial and cosmic dimensions</i></p>

- **Difficulty rises steadily.** Early sections are short and teach one idea each. Later sections are long and mix everything you have learned.
- **Falling depends on where you are.** A safe platform below just costs you a moment. Elsewhere you slide back down a section, respawn at a checkpoint, or, over a bottomless drop, lose real ground. Some ledges let you catch yourself or a teammate.
- **Leave and come back exactly where you were.** Your position, checkpoint, best altitude, story progress, collectibles, achievements, times and cosmetics are all saved.
- **A camera that helps.** Smooth player control while you climb, set angles for tricky obstacles, and cinematic shots for story moments.

## The Fallen Champion

Long ago, one climber reached the summit. Something happened up there. They came back changed, took control of the mountain, and now bend its dimensions to keep everyone else from reaching the top.

- They **speak to you** as you climb, and their story comes out piece by piece.
- They **reshape the mountain**: traps, hazards, and changes to the obstacles while you are on them.
- They **taunt you** when you fall a long way, and grow more aggressive the higher you get.
- They **play fair.** Every trick can be read and beaten; nothing kills you at random.

The final encounter is not a fight. It is the **Ultimate Parkour Trial**, a course the Champion built to break climbers, testing every mechanic in the game, chain teamwork included. Beat it to reach the summit and see the ending.

After the summit: replay the climb, **Hardcore** mode, **New Game+**, co-op challenges, and the leaderboards.

## Speedrunning

| Feature | |
|---|:-:|
| Global solo leaderboard | ✓ |
| Global co-op leaderboard, ranked separately for 2, 3 and 4 players | ✓ |
| Friends leaderboard | ✓ |
| Ghost racing against your own and others' runs | ✓ |
| Live races | ✓ |
| Personal bests and team records | ✓ |

Every submitted time is checked on the server before it counts. Top runners earn exclusive cosmetics: trails, auras, animations and chain styles that cannot be bought.

## Two promises

### Cosmetic only

- **Nothing you can buy makes you better.** Purchases and the in-game currency are for looks: trails, auras, outfits, animations, emotes, victory poses, effects and chain styles.
- **A cosmetic chain is only paint.** Gold, glowing or animated, every chain has exactly the same weight, length and pull as the default one.
- **Currency is earned by playing:** new heights, finished sections, hidden collectibles, daily and weekly challenges, personal records and seasonal events.
- **Seasonal events without a battle pass.** Halloween, Christmas, summer and limited-time events come and go; the main climb is always there.

### Fair and safe

- **The server decides.** Progress, currency, times and purchases are validated on the server, never trusted from a player's device.
- **No lost or doubled rewards.** Reconnecting can never duplicate a reward, overwrite newer progress or break a party.

## Music and sound

Every region gets its own original soundtrack, composed and produced for the game, with orchestral pieces for the big story moments and music that changes smoothly as you climb from one region into the next. The chain, every jump, landing, fall and checkpoint get their own sound effects, set in place with environmental audio for each region.

## How it will work

```mermaid
flowchart LR
    subgraph Lobby[Public lobby server]
        L1[Party system<br/>up to 4]
        L2[Shop, inventory<br/>leaderboards, stats]
    end
    subgraph Climb[Private climb server]
        C1[Movement<br/>and abilities]
        C2[Chain physics<br/>formations]
        C3[Checkpoints<br/>and falling]
        C4[Champion events<br/>and story]
        C5[Speedrun timer<br/>validation]
    end
    L1 -- teleport party --> Climb
    Climb -- reserved server<br/>rejoin --> L1
    Climb --> D[(Saved progress<br/>per player)]
    Lobby --> D
    C5 --> B[(Leaderboards)]
```

- **Lobby and climb are separate servers.** The lobby handles parties, the shop and leaderboards, then sends each party to its own private climb server. A player who disconnects can rejoin the same climb.
- **Server authoritative.** The server owns progress, rewards and timing. Players' devices handle input, camera and effects, with prediction so movement still feels instant.
- **Modules, not one big script.** Movement, chains, checkpoints, story events, the timer and saving are separate modules with clear boundaries, so each can be tested on its own and new regions reuse them.
- **Obstacles are reusable pieces.** Moving, disappearing and swinging platforms, ropes and gravity zones are built once and configured per region, so the mountain grows by placing pieces, not by writing new code for every section.
- **Saving is built to be safe.** Each player's data is keyed by their Roblox user ID and written so that a reward is granted once, even if the player drops at the worst moment.

Built with Luau and Roblox Studio, synced from this repository with [Rojo](https://rojo.space/). Formatting by [StyLua](https://github.com/JohnnyMorganz/StyLua), linting by [Selene](https://github.com/Kampfkarren/selene), checks on every pull request with GitHub Actions.

## Testing

Anything that can be checked automatically is checked automatically, on every pull request, and a failing check blocks the merge. Each test is labelled by what it needs, because not everything can be tested by a machine:

| Kind | Examples |
|---|---|
| **Runs in CI** | Formatting, linting, type checks, chain maths, save-data rules, reward and economy logic, leaderboard validation |
| **Needs Roblox Studio** | Physics behaviour, checkpoints, camera, saving and loading against real data stores |
| **Needs several live players** | Four-player chains under lag, parties, disconnects and rejoins |
| **Needs a person** | How it looks, how it feels, whether an obstacle is fun |

A feature is finished only when its tests pass and it has been played in Studio.

## Roadmap

Built one part at a time: a part ships only when it is finished and tested.

| | Milestone | What it covers |
|:-:|---|---|
| ✅ | **0 · Setup** | Repository, toolchain, formatting, linting, type checking, CI pipeline |
| ⏳ | **1 · Playable prototype** | A short test climb with basic movement, one chain between two players, a checkpoint |
| 🗓️ | **2 · Technical foundation** | Full movement, chain physics and formations, solo and co-op, parties, private servers, saving, checkpoints, camera, basic HUD, a test area |
| 🗓️ | **3 · Vertical slice** | The first regions fully built and polished, with music, as a sample of the finished game |
| 🗓️ | **4 · Core systems** | Story and the Champion, speedrun timer and leaderboards, currency, shop, cosmetics, achievements |
| 🗓️ | **5 · The mountain** | The remaining regions, up to the Ultimate Parkour Trial |
| 🗓️ | **6 · Story and audio** | Cinematics, dialogue, the ending, every region's soundtrack |
| 🗓️ | **7 · Testing and optimisation** | Performance on phones, tablets, consoles and PC, load and exploit testing |
| 🗓️ | **8 · Release** | Launch preparation |

## Working on it

```
src/server/   → ServerScriptService.Server                  runs on the server
src/client/   → StarterPlayer.StarterPlayerScripts.Client   runs on each player's device
src/shared/   → ReplicatedStorage.Shared                    modules used by both
```

1. Install the tools pinned in [`rokit.toml`](rokit.toml) (Rojo, StyLua, Selene), for example with [Rokit](https://github.com/rojo-rbx/rokit): `rokit install`.
2. Open a place in Roblox Studio and install the Rojo plugin: `rojo plugin install`.
3. Run `rojo serve` in this folder, then click **Connect** in the Rojo plugin.
4. Before committing: `stylua src` and `selene src`.

## License

All rights reserved. The source is public to read, but no part of it, including the music and art, may be copied or reused without written permission. See [LICENSE](LICENSE).
