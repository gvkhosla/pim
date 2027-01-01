# Pim

**Use [Pi Roam](https://pi.dev/roam) from your iPhone.** An unofficial app.

It comes in two parts, both in this repository:

- **The iPhone app**, where you start, follow and steer your agents.
- **A small Pi Roam plugin**, which you add to the Pi on your Mac so the app can talk to it.

Your agents, chats and files stay on your Mac. The app does nothing without Pi Roam.

> [!IMPORTANT]
> **Pim is not made, endorsed or supported by Earendil.** [Pi Roam](https://pi.dev/roam) is made by
> [Earendil](https://earendil.com), and the Pi and Pi Roam names and logos are theirs. Please report problems with this
> app [here](https://github.com/gvkhosla/pim/issues), not to them.

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/hero-dark.png">
  <img src="docs/hero-light.png" width="100%" alt="Pim: use Pi Roam from your iPhone. Home with a question to answer and a session at work, and the spaces with their state">
</picture>

- **See what needs you** first: answer your agents' questions right on Home
- **Run many at once:** what each session does now, its subagents, and one message, stop or move for several
- **A chief**, if you want one: an agent that hands work to sessions across your spaces and checks what comes back
- **Ask Pi** by typing or talking, from Home, a space, Siri or the Action button
- **Follow the work live**: every command, file and edit, with its output or changed lines on a tap
- **Use other machines**: add a server over SSH, have Pi set up a new one, and pick where a session works
- **Open in Pi Roam**: the full page inside the app, for what has no screen here yet (iOS 26.2 or later)
- **Send screenshots**, photos and files
- **Pick the model** and how hard it thinks, per session
- **Goals** that you and your agents check off together
- Rename, pin, move and archive sessions

## See it

<p align="center">
  <img src="docs/demo.gif" width="300" alt="An agent's question is answered on Home, a session's three agents are opened, and the chief is asked how everything is">
</p>

<picture>
  <source media="(prefers-color-scheme: dark)" srcset="docs/more-dark.png">
  <img src="docs/more-light.png" width="100%" alt="The chief's overview, a session's three agents, a goal with steps to check off, and two sessions selected">
</picture>

## Set it up

**You need**

- A Mac running [Pi Roam](https://pi.dev/download) 1.10 or newer
- [Xcode](https://apps.apple.com/app/xcode/id497799835) 26 or newer, opened once
- An iPhone with iOS 26 or newer, and a cable
- [Tailscale](https://tailscale.com/download), free, on both the Mac and the iPhone, signed in to the same account

### 1. Add the plugin to Pi

In Pi Roam, open **Plugins**, press **Add plugin** and paste:

```
https://github.com/gvkhosla/pim
```

### 2. Let your phone reach your Mac

In Terminal:

```sh
git clone https://github.com/gvkhosla/pim
cd pim
./connect.sh
```

It prints a private address. In Pi Roam, open Global's **Settings**, **This Pi**, **Public address**, and add it there.
Only devices on your own Tailscale network can open it.

The first time, Tailscale may show a link to turn on HTTPS. Open it, agree, and run `./connect.sh` again.

### 3. Put the app on your iPhone

1. In Xcode, open **Settings**, **Accounts** and add your Apple account. A free one works.
2. On the iPhone, turn on **Settings**, **Privacy & Security**, **Developer Mode**. If it isn't there, connect the
   phone to the Mac with Xcode open first.
3. Connect the iPhone, unlock it, and run:

```sh
./app/install.sh
```

If the iPhone says the developer isn't trusted, open **Settings**, **General**, **VPN & Device Management**, tap your
account and trust it.

### 4. Sign in

1. On the Mac, in Pi Roam: **Your settings**, **Sign-ins and security**, **Sign in another device**. A code appears.
2. On the iPhone, open **Pim** and tap **Scan code**. Use the button in the app, not the Camera app: the code works
   once, and Camera would spend it on Safari.

That's it. Ask Pi something.

### Or let Pi do it

Paste this into a Pi Roam session on your Mac:

> Set up https://github.com/gvkhosla/pim on this Mac and my iPhone. Read its README and scripts first, tell me
> what you will change, and ask me for the steps only I can do.

## Good to know

- **Every 7 days** an app signed with a free Apple account stops opening. Run `./app/install.sh` again; you stay signed
  in. With a paid Apple Developer account it lasts a year.
- **Your Mac has to be awake.** Asleep, it can't be reached.
- **Alerts may come late.** Without a push server, iOS decides when the app may look for answers.
- **To update:** `git pull`, then `./app/install.sh`, and update the plugin on Pi's Plugins page.
- **Diagrams in answers** (a `mermaid` code block) are drawn in the app, the way Pi Roam's page draws them. One that
  can't be drawn shows its code instead.

## Other machines

Agents can work on a server instead of your Mac. Your Mac still runs Pi and directs them, so it has to stay awake.

- **Add a server you have:** tap your account on Home, **Machines**, **Server over SSH**. Compare the fingerprint it shows
  with your provider's before you trust it. Pi signs in with the SSH keys already on your Mac.
- **Have Pi create one** at Hetzner, exe.dev, Vakna or elsewhere: this starts a session that is told to show you the
  price and wait for your yes. You need an account there, signed in on your Mac.

Then pick it with the folder button when you ask, or under **Works on** in a session's menu.

## Is it safe?

- Nothing is put on the public internet. The address works only on your Tailscale network, over https.
- Everybody still has to sign in. The app uses Pi's own sign-in, kept in the iPhone's keychain, and can do what you can
  do in Pi, nothing more.
- Lost your phone? In Pi: **Your settings**, **Sign-ins and security**, **Sign-ins**, and sign it out. Remove it from
  Tailscale too.
- What you ask goes from your Mac to the model provider you chose, as always with Pi. Dictation stays on the phone where
  your language allows it; otherwise Apple handles the audio.
- The app collects nothing. A Pi plugin can reach everything in your Pi, so read this one before you install it.

To undo it all: `./connect.sh off`, remove the address and the plugin in Pi, and delete the app.

## Troubleshooting

| What you see | What to do |
| --- | --- |
| Could not connect to the server | Turn Tailscale on on the phone; wake the Mac |
| "This link was used or has expired" | Make a new code; each works once, for 10 minutes |
| "This Pi doesn't have the iOS app plugin" | Step 1, and check that it is on |
| Pi answers with 403 in Safari | Add the address under Public address (step 2) |
| The build stops at signing | Open Xcode, Settings, Accounts, and sign in again |
| Wrong iPhone or account | Delete `app/Local.xcconfig` and run `./app/install.sh` again |

## How it works

The root of the repository is the plugin, [`app/`](app) the SwiftUI app. The plugin serves JSON under
`/x/khosla.ios/`; every request is signed in and acts as that person through the objects Pi's own pages use, so Pi's
roles decide what it may see and do. Spaces are Pi's projects. A goal is a Pi document with checkboxes. Files travel over
Pi's own upload and download.

The chief is an ordinary session with instructions of its own (change them in its Settings) and the Editor role in the
spaces you pick, so it can start, write to, move and archive sessions there. It is told to ask before it sends, buys,
publishes or deletes anything; that is an instruction, not a lock. Archive the session to be rid of it. Several agents at
once use more of your model budget.

<details>
<summary>Routes</summary>

| Route | Does |
| --- | --- |
| `GET home` | spaces and sessions, what the working ones do, open questions, the chief |
| `POST questions/:id/answer` `{ text }`, `decline` | answers a question |
| `POST chief` `{ spaces }` | makes the chief, or lets it into more spaces |
| `GET sessions/:id/agents` | its subagents; `?agent=` on a session reads one |
| `POST sessions` `{ place?, text?, name?, model?, requestId }` | starts a session |
| `GET sessions/:id?items=&live=` | the transcript; with the versions seen, waits for a change |
| `POST sessions/:id/messages` `{ text, files?, agent?, after?, requestId }` | sends, into the run or after it; a repeated `requestId` is taken once |
| `POST sessions/:id/files` `{ name }` | where to upload a file for the next message |
| `POST sessions/:id/stop`, `read`, `name`, `pin`, `move`, `archive`, `restore`, `model` | changes a session |
| `GET sessions/:id/models`, `GET models?place=` | the models offered |
| `GET sessions/:id/steps/:entry?call=` | one step whole: input, output, changed lines |
| `GET sessions/:id/location`, `POST …` `{ machine, folder }` | where a session works, and moving it |
| `GET machines`, `POST machines/scan`, `POST machines` | the machines, a server's keys to compare, and adding it |
| `GET archived` | archived sessions |
| `POST spaces` `{ name }`, `POST spaces/:id/name` | makes and renames spaces |
| `GET documents`, `GET documents/:workspace/:id`, `POST …/step` | documents, goals, and checking a step off |

</details>

### Develop

The server tests start a real, temporary Pi. They need Pi Roam's packages in a `node_modules` folder above the
repository, and Node 26.15.1: `npm test`. `test/demo.ts <file>` keeps such a Pi running with sample sessions and writes a
sign-in link to the file; the app's tests use it:

```sh
cd app && xcodegen generate
TEST_RUNNER_ROAM_LINK="$(cat link.txt)" xcodebuild test -project Roam.xcodeproj -scheme Roam \
  -destination 'platform=iOS Simulator,name=iPhone 17 Pro'
```

`pictures/make.sh` makes the pictures, the film and the icon anew, from the app and a Pi with invented projects.

Not there yet: push notifications, widgets, a share sheet, and scrolling back past the newest messages. Issues and pull
requests are welcome.

## Credits

**What is theirs:** [Pi Roam](https://pi.dev/roam), and the Pi and Pi Roam names and logos, belong to
[Earendil](https://earendil.com). Pim connects to Pi Roam and is built on its plugin API; its own logo is a
nod to theirs. Credit to
[@badlogicgames](https://x.com/badlogicgames), [@mitsuhiko](https://x.com/mitsuhiko) and the team, who built what makes
this possible.

**What is ours:** the app and plugin code in this repository, vibe-slopped by
[@geetkhosla](https://x.com/geetkhosla) and inspired by
[@amadad](https://x.com/amadad/status/2136579239147082049)'s iOS app.

The app's typeface is [Atkinson Hyperlegible Next](https://github.com/googlefonts/atkinson-hyperlegible-next), under the
[SIL Open Font License](app/Sources/Fonts/OFL.txt).

Diagrams in answers are drawn with [Pele](https://github.com/obsidianmd/pele), under the
[MIT licence](app/Sources/Diagrams/pele.LICENSE.txt): the same renderer Pi Roam's page uses.

The [MIT licence](LICENSE) here covers that code only. It gives no rights to Earendil's names or logo; see
[their brand guidelines](https://elanor.earendil.com/brand).
