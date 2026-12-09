# Quokka

Your Claude Code quotas at a glance, in the macOS menu bar and on your desktop.

Quokka comes with menu bar gauges and two desktop widgets.

## Menu bar

Two small gauges show the current session (top) and the current week (bottom). They turn orange at 70% and red at 90%. 
<p align="center">
  <img width="195" height="33" alt="image" src="https://github.com/user-attachments/assets/5ed8c7db-655d-434e-b34f-bab1ab1dc54d" />
  <img width="195" height="33" alt="image" src="https://github.com/user-attachments/assets/1cdcd40f-3b17-4ff5-b2d1-d5f7c3341dc4" />
  <img width="195" height="33" alt="image" src="https://github.com/user-attachments/assets/7f85965f-4288-4d5d-a228-7992240374c7" />
</p>

Click them for exact percentages, reset times and refresh settings.
<p align="center">
  <img width="304" height="271" alt="image" src="https://github.com/user-attachments/assets/ae30ec09-70e1-424a-ac01-4846ec047786" />
</p>

## Desktop widgets

<p align="center">
  <picture>
    <source media="(prefers-color-scheme: dark)" srcset="docs/widgets-dark.png">
    <img width="412" alt="The Gauges and Rings widgets" src="docs/widgets-light.png">
  </picture>
</p>

Two small widgets show the same quotas on the desktop or in Notification Center:

- **Gauges**: session and week as two bars, with their reset times.
- **Rings**: the session inside, the week outside.

To add one, right-click the desktop, choose **Edit Widgets** and search for Quokka.

The app does the work: the widgets show what it reads, update when it refreshes and use the language chosen in the app. Click a widget to refresh right away: it dims until the new quotas arrive. If the app has been quit, the widgets dim after an hour to show the data is outdated.

Quotas are read with Claude Code's `/usage` command, which never calls the model: checking them uses no tokens.

## Requirements

- macOS 14 (Sonoma) or later, Apple silicon or Intel
- [Claude Code](https://docs.claude.com/en/docs/claude-code/setup) installed and logged in with a Claude subscription (Pro or Max)

## Download

1. Download `quokka-x.y.z.zip` from the [latest release](https://github.com/cmtdrt/quokka/releases/latest).
2. Unzip it and move **Quokka** to your Applications folder before opening it: the widgets only work from there.
3. Open it. The gauges appear in the menu bar and the widgets in the widget gallery.

The app is not notarized by Apple, so macOS blocks it the first time. To open it anyway, go to **System Settings → Privacy & Security** and click **Open Anyway** next to the Quokka message. Or run once in a terminal:

```bash
xattr -dr com.apple.quarantine "/Applications/Quokka.app"
```

If the widgets don't show up in the gallery after **Open Anyway**, quit Quokka, run the command above, then open it again.

## Build from source

Requires the Apple Command Line Tools (`xcode-select --install`).

```bash
git clone https://github.com/cmtdrt/quokka.git
cd quokka
./scripts/build.sh --install
```

The script builds the app, copies it to `/Applications` and launches it. To update, run `git pull` then the same script.

## License

[MIT](LICENSE)
