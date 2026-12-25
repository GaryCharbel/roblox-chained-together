# roblox-game

Roblox game project. Code lives in `src/` and is synced into Roblox Studio with Rojo.

| Folder | Goes to in Studio | Runs on |
| --- | --- | --- |
| `src/server` | ServerScriptService.Server | Server |
| `src/client` | StarterPlayer.StarterPlayerScripts.Client | Each player's device |
| `src/shared` | ReplicatedStorage.Shared | Both (ModuleScripts) |

## Working on it

1. Open the place in Roblox Studio.
2. Run `rojo serve` in this folder.
3. In Studio, open the Rojo plugin and click Connect.
