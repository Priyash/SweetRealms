# Play it on your iPhone

You need a Mac with a current Xcode (26.2 or newer), an iPhone on iOS 18 or newer, a cable, and any Apple account. No paid membership.

## Once

1. Install Xcode from the Mac App Store and open it one time so that it installs the iOS parts.
2. In Terminal:

   ```bash
   brew install xcodegen
   git clone --depth 1 -b work/living-atlas-rare-match https://github.com/Priyash/SweetRealms.git
   cd SweetRealms
   xcodegen generate
   open SweetRealms.xcodeproj
   ```

3. In Xcode, Settings, Apple Accounts: add your Apple account.
4. Click the blue SweetRealms project at the top left, the SweetRealms target, then Signing & Capabilities. Under Team choose your name (Personal Team). If Xcode says the identifier is taken, add your initials to the end of `com.priyash.sweetrealms.dev`.
5. Plug in the iPhone, unlock it and tap Trust.
6. On the iPhone: Settings, Privacy & Security, Developer Mode, on. The phone restarts. The switch appears only after the phone has been connected to Xcode.

## Play

1. At the top of Xcode choose the scheme **SweetRealms Play** and your iPhone. This version runs at full speed; the other scheme is slower because it is made for finding errors.
2. Press Run (the triangle). The first build takes several minutes.
3. If the iPhone says the developer is not trusted: Settings, General, VPN & Device Management, your account, Trust. Then open the game.

With a free account the game stops opening after 7 days. Press Run again to renew it; your progress stays. The shop shows test prices only while the game was started from Xcode, and nothing is charged.

## Getting a newer version

```bash
git pull
xcodegen generate
```

`xcodegen generate` forgets the team you chose. To keep it, write your team ID in `project.yml` next to `DEVELOPMENT_TEAM`.

## What to look for

- Does anything stutter, above all when several powers fire at once? Does the phone get warm after ten minutes?
- Is the text readable, and is anything hidden behind the Dynamic Island or the home bar?
- Is the sound balanced: music against effects, speaker against headphones?
- Does a jewel lift under your finger at once?
- Which level was the first that felt unfair, and which felt dull?

A screen recording (Control Centre) says more than a description. Send it with one line on what bothered you.
