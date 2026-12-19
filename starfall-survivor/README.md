# Realm Survivor (Godot 4.8 — Landscape Co-op for iPad & Browser)

An 8-bit medieval co-op dungeon crawler in **landscape `1280×720`**, designed to run natively in Godot or directly in **iPad Safari via a browser link**, with WebSocket room-code multiplayer!

## Play on iPad via Browser Link (No Xcode / No App Store!)
1. **Install Web Export Templates (one-time, 2 clicks in Godot 4.8)**:
   - Open `project.godot` in Godot 4.8.
   - Go to **Editor → Manage Export Templates → Download and Install**.
2. **Export the Browser Build**:
   - Go to **Project → Export…**.
   - Pick the pre-configured **`Web (iPad / Browser)`** preset *(already set to single-threaded mode so iPad Safari works without special COOP/COEP headers!)*.
   - Click **Export Project** → save to `build/web/index.html`.
3. **Start the Co-op Relay Server** *(for multiplayer)*:
   - Double-click **`start_relay.bat`** (uses Godot 4.8 headlessly on port `8081` — no Python or Node needed!).
4. **Serve the Link to your iPad**:
   - Right-click **`serve_ipad.ps1` → Run with PowerShell** (or run it from PowerShell).
   - On your iPad (same Wi-Fi), open Safari and go to:
     - **`http://192.168.86.21:8080/`** *(the script prints your current LAN IP automatically!)*
   - Tip: In Safari tap **Share → Add to Home Screen** for full-screen landscape app mode!
5. **Want a public internet link for friends anywhere?**
   - Upload `build/web/` to **itch.io**, **Netlify**, or **GitHub Pages** (all free static hosts!).
   - Host the relay (`scenes/relay_server.tscn`) on any small VPS/cloud box with `wss://` or share over LAN / Tailscale.

## Co-op Multiplayer (Up to 4 Players)
- In the right-side **CO-OP MULTIPLAYER** panel:
  - **Host**: Enter your name and tap **`HOST`** → share the 4-letter Room Code (e.g. `KNGT`).
  - **Friend on iPad/Browser**: Enter the same Room Code and tap **`JOIN`**.
  - On Web builds, the server URL automatically fills from the page hostname (`ws://<host>:8081`).
  - Tap **`ENTER REALM`** to start together! Teammates share the dungeon, **Minimap** (emerald dots), **Boss HP**, **Treasure Chests**, and **Exit Portal**!

## Controls
- **iPad / Touch**: Left thumb drags anywhere on the left to move (`TouchJoystick`); right thumb holds **`ATK`** to shoot and taps **`SKILL`** for your class ability.
- **Desktop**: `WASD` / Arrow keys to move, hold **`Space` / `J` / `Z`** to shoot, **`E` / `K` / `X` / `Shift`** for your hero ability.
