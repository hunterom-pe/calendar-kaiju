# Calendar Kaiju (Lizzie) 🦖⚡️

**Calendar Kaiju** is a native macOS menu bar app written in Swift and AppKit featuring **Lizzie**, an 8-bit pixel art Kaiju inspired by the classic arcade game *Rampage*. 

Lizzie stomps across your screen to alert you about upcoming Apple Calendar meetings and on-demand via a global system hotkey!

---

## 🌟 Key Features

- **Menu Bar Agent (`LSUIElement = true`)**: Operates quietly in the macOS menu bar with zero Dock clutter. Includes a custom monochrome status item that automatically matches macOS Light Mode & Dark Mode.
- **Apple Calendar Integration (`EKEventStore`)**: Polls Apple Calendar every 60 seconds for events starting within a user-configurable lead time (**2m**, **5m**, or **10m**). Avoids duplicate alerts via event occurrence tracking.
- **Global Hotkey (`Cmd + Option + L`)**: Global Carbon hotkey to summon Lizzie anytime for a friendly greeting. Works system-wide across all applications without requiring Accessibility permissions!
- **Dynamic 8-Bit Pixel Animation & Physics**:
  - **Random Spawn Directions**: Lizzie randomly enters from either the **Left** or **Right** side of the screen.
  - **Random Vertical Height**: Spawns at a random vertical position anywhere on your screen.
  - **Speech Bubbles**: Displays meeting alerts (`[Time]: [Title]`) or random friendly greetings (*"RAWR! Take a water break!"*, *"RAWR! Keep up the great work!"*).
  - **Screen-Shake Physics**: Synchronized 2-pixel vertical screen-shake offset on footfalls.
  - **Procedural 8-Bit Audio**: Plays an 8-bit synth Kaiju roar wave when pausing to greet you.

---

## 🛠 Building & Running

### Requirements
- macOS 12.0 or newer
- Xcode 14.0 or newer

### Building with Xcode Command Line
```bash
# Clone repository
git clone https://github.com/hunterom-pe/calendar-kaiju.git
cd calendar-kaiju

# Build debug target
xcodebuild -project LizzieKaiju.xcodeproj -scheme LizzieKaiju -configuration Debug -derivedDataPath ./build build

# Launch Calendar Kaiju
open ./build/Build/Products/Debug/LizzieKaiju.app
```

---

## ⌨️ Global Hotkey & Menu Options

- **`Cmd + Option + L`**: Summon Lizzie immediately for a friendly greeting stomp across the screen.
- **Menu Bar Icon**:
  - 🦖 **Summon Lizzie (Say Hi)**
  - ⏰ **Test Meeting Alert Stomp**
  - ⚙️ **Calendar Lead Time** (2 Minutes / 5 Minutes / 10 Minutes)
  - 🚪 **Quit Lizzie**

---

## 📄 License
MIT License.
