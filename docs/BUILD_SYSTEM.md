# Dismantle World — Build & Deployment System Architecture

This document describes the complete build, test, export, and deployment pipeline for **Dismantle World** across local development (Termux ARM64), remote compilation/testing (Linux x86_64 VPS), continuous integration (GitHub Actions), and physical Android hardware deployment (ADB wireless).

---

## 1. System Topology

```
+-----------------------------------------------------------------------------+
| 1. LOCAL DEVELOPMENT (Termux / ARM64 Android)                               |
| - Source checkout: /data/data/com.termux/files/home/dismantle-world          |
| - Fast Git operations, file editing, asset management                       |
| - Local ADB client bridging directly to physical Android OS (127.0.0.1:5555)|
+-----------------------------------------------------------------------------+
                                      |
                           (SSH rsync / git push)
                                      v
+-----------------------------------------------------------------------------+
| 2. COMPILATION & TEST HARNESS (Dedicated Linux VPS - x86_64)                 |
| - Godot 4.7-stable Headless binary: /root/Godot_v4.7-stable_linux.x86_64    |
| - Godot MCP Daemon (`eb242cxv`): project_manage, scene_manage, script_manage|
| - Headless Verification: tests/smoke_test.gd & tests/gameplay_verification.gd|
| - Fast APK Compilation (~12s debug export): build/dismantle_world.apk       |
+-----------------------------------------------------------------------------+
               |                                              |
     (Milestone Release)                              (git push main)
               v                                              v
+------------------------------------------------+ +--------------------------+
| 3. PHYSICAL HARDWARE (Device via ADB)          | | 4. GITHUB ACTIONS CI     |
| - Reserved for milestone verification only     | | - ubuntu-latest          |
| - Wireless target: 127.0.0.1:5555              | | - Headless syntax check  |
| - Package: com.merlo45.dismantleworld          | | - Full test suite pass   |
| - Hardware Telemetry (screencap + logcat)      | | - Clean APK export test  |
+------------------------------------------------+ +--------------------------+
```

---

## 2. Headless MCP Toolchain Integration

The development pipeline integrates directly with the **Godot MCP Server** (`mcp-router` id: `eb242cxv`) running against the headless project checkout on the VPS (`/root/dismantle-world`).

### Supported MCP Capabilities:
* **`project_manage` (`7fade5e5`):**
  - `action: "load"` — Initializes and validates `project.godot` path and configuration.
  - `action: "test"` — Executes the project test harness headless in ~2.5 seconds with zero compilation overhead.
* **`scene_manage` (`eaa953e3`):**
  - `action: "list"` — Enumerates all `.tscn` packed scenes in the project.
  - `action: "open"` / `action: "save"` — Inspects and manipulates scene resources.
* **`node_manage` (`d3ee3bf9`):**
  - `action: "find"` — Traverses scene node trees and retrieves type hierarchies and paths.
  - `action: "get_properties"` / `action: "set_property"` — Queries and updates scene node properties.
* **`script_manage` (`2263449d`):**
  - `action: "read"` — Reads GDScript files directly via the Godot resource loader.
  - `action: "patch"` / `action: "create"` — Safely modifies script files with engine syntax validation.

---

## 3. Environment & Prerequisites

### A. Local Development Node (Termux)
- **Git** configured with clean commit hooks and conventional commit format.
- **ADB** Android Debug Bridge client (`~/bin/adb`) paired to loopback port `5555`.
- **SSH** client with key authentication to the dedicated compilation VPS (`root@10.9.0.1:2222`).

### B. Remote Build & Test Server (Linux VPS)
- **Operating System:** Ubuntu 22.04 LTS (x86_64)
- **Godot Engine:** `Godot_v4.7-stable_linux.x86_64` (headless binary)
- **Android SDK:** Platforms `android-34`, build-tools `34.0.0`, commandlinetools
- **Export Templates:** Located at `~/.local/share/godot/export_templates/4.7.stable/`
- **Keystore:** Android debug keystore at `~/.android/debug.keystore`

---

## 3. The 5-Step Build & Verification Workflow

### Step 1: Headless Verification Loop (On VPS)
Before any commit or build, sync source code to the VPS and run the headless verification suite:
```bash
# Sync local changes to VPS workspace
rsync -azP --delete --exclude '.git' \
  -e 'ssh -p 2222' \
  /data/data/com.termux/files/home/dismantle-world/ \
  root@10.9.0.1:/root/dismantle-world/

# Run headless verification suite
ssh -p 2222 root@10.9.0.1 \
  "/root/Godot_v4.7-stable_linux.x86_64 --headless --path /root/dismantle-world -s tests/gameplay_verification.gd"
```
The suite runs over 210 isolated unit, integration, and scenario tests covering player movement, combat combos, inventory, crafting, chunk persistence, boss logic, audio events, and HUD states. All tests must exit with code 0 and `0 FAILED`.

### Step 2: Version Bumping
When releasing a new milestone:
1. Update `export_presets.cfg`:
   - `version/name="vX.Y.Z"`
   - `version/code=N`
2. Update `scenes/main/title_screen.tscn`:
   - Version label text: `vX.Y.Z`

### Step 3: Headless APK Compilation
Trigger the Godot Android export template compiler on the VPS:
```bash
ssh -p 2222 root@10.9.0.1 \
  "mkdir -p /root/dismantle-world/build && /root/Godot_v4.7-stable_linux.x86_64 --headless --path /root/dismantle-world --export-debug 'Android' /root/dismantle-world/build/dismantle_world.apk"
```
The resulting `.apk` includes compiled GDScript byte-tokens, 3D GLB assets, audio banks, and OpenGL ES 3.0 shaders.

### Step 4: Device Deployment & Auto-Launch
Pull the fresh APK from the VPS and install it over the wireless ADB bridge:
```bash
# Download compiled APK to Termux
scp -P 2222 root@10.9.0.1:/root/dismantle-world/build/dismantle_world.apk /data/data/com.termux/files/home/dismantle-world/build/

# Stream install to connected Android device
~/bin/adb install -r /data/data/com.termux/files/home/dismantle-world/build/dismantle_world.apk

# Launch game activity
~/bin/adb shell am start -n com.merlo45.dismantleworld/com.godot.game.GodotAppLauncher
```

### Step 5: Live Hardware Audit & Telemetry
Verify the build visually and ensure 0 runtime errors:
```bash
# Wait for initial splash / menu load (2-3 seconds)
sleep 3

# Capture live screen
~/bin/adb shell screencap -p /sdcard/live_audit.png
~/bin/adb pull /sdcard/live_audit.png /path/to/artifacts/

# Query logcat for Godot crashes or script errors
~/bin/adb logcat -d | grep -E "godot|SCRIPT ERROR|CRASH" | tail -n 25
```

---

## 4. Mobile Hardware Guardrails & Memory Constraints

To maintain 60 FPS and prevent Android Low-Memory Killer (LMK) termination:
1. **Compatibility Renderer (OpenGL ES 3.0):** No Vulkan pipeline overhead or dynamic cluster compute shaders.
2. **Shadow Budgets:** Directional sunlight only; zero real-time point-light or omni-light shadows.
3. **Chunk Bitset Serialization:** Destructible state is persisted as packed bitfields per 64m sector, limiting save footprint to under 80 KB for 20,000 objects.
4. **Particle & Decal Pooling:** `DebrisBurst` and `FloatingText` nodes are reused via object pooling; all pooled entities are cleared on region transitions.
5. **LMK Build Safe-Guards:** Never execute heavy Gradle or engine compilation directly inside Termux on the phone. All builds are delegated to the VPS server.
