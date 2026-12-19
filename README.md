# PATANG WARS 🪁

A zero-budget, Android-first 3D kite-fighting game prototype built with Godot 4.4.

## Included in the current prototype

- Procedural 3D rooftop city environment and sky
- Kite flight with wind, steering, tether response, visible dor line and speed
- First-person and third-person camera toggle
- Touch buttons plus mouse/touch-drag steering
- Three-round rival tournament with win/lose progression
- Room host/join using ENet and direct host IP on UDP port 24567
- Multiplayer text chat
- Microphone capture and relayed live voice packets
- Networked player-kite position updates with client-side interpolation
- Basic chat message length limit
- Offline free-flight practice mode and tournament mode switch
- Three wind presets: calm, normal and strong
- Pause menu with resume and tournament restart
- Automatic day/night lighting and sky-color cycle
- Local saved coins, XP and once-per-day reward
- 60 selectable kite colorways, with unlock costs and saved selection
- Host-checked online kite-duel winner result for peer-hosted rooms
- HUD profile display for coins, XP and selected kite color

## Important multiplayer limits

This is an early peer-hosted multiplayer implementation, not a production matchmaking service. The host must be reachable by other players. Public internet play may require router UDP port forwarding or a suitable relay/VPN; local Wi-Fi/LAN is the easiest first test. No free always-on relay or dedicated server is included. Voice quality, Android microphone permission/export configuration, and multi-device connectivity still require real-device testing. GitHub Actions validation is not a substitute for that testing.

The game currently has a local AI rival tournament and an early host-checked online kite duel. The online duel is a basic peer-hosted prototype, not a competitive authoritative server: latency, simultaneous cuts, reconnects and multi-device fairness need testing. Matchmaking, accounts, persistent leaderboards, team modes, battle royale rules, cosmetics inventory and anti-cheat are not complete.

## Android export preset

The repository now includes an Android ARM64 export preset (`export_presets.cfg`) using package ID `com.sufyan.patangwars`, immersive landscape play, and internet/microphone permissions. To produce an APK, install the matching Godot 4.4.1 Android export templates, OpenJDK 17 and Android SDK, configure the Android SDK/Java paths in Godot Editor Settings, then choose Project → Export → Android. The preset alone does not contain the export templates or SDK, so it does not mean an APK has already been built.

## Open in Godot

Open this repository folder in Godot 4.4.x and run `scenes/main.tscn`.

## Zero-budget policy

The project targets free tooling. No paid API, paid hosting, subscription, or billing dependency is intentionally added. Any future online service must be evaluated against its free-tier limits before being included.
