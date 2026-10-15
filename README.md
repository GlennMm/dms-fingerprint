# Fingerprint

A [DankMaterialShell](https://github.com/AvengeMedia/DankMaterialShell) plugin for managing fingerprints with fprintd: enroll, test and delete fingers from the bar or the Control Center.

![Screenshot](screenshot.png)

## Features

- Bar widget with a popout that shows both hands. Click a finger to enroll it.
- Enrollment progress (`4/13`) in the popout and on the bar pill, with hints when a scan doesn't read ("lift your finger fully", "press firmly and centred").
- Test a match against any enrolled finger, or against a specific one.
- Delete a finger (click the bin twice to confirm).
- Control Center tile: click to test a match, expand for the full panel.

## Requirements

- DMS 1.6.0 or newer
- [fprintd](https://fprint.freedesktop.org/) with a supported reader
- `stdbuf` (coreutils)
- Optional: `busctl` (systemd), used to read how many scans the sensor needs. Without it, enrollment still works but the progress bar has no total.

The plugin manages enrolled prints only. Turning fingerprint login on for the lock screen, `sudo` or the greeter is done in DMS settings or in PAM. See the [Arch Wiki on fprint](https://wiki.archlinux.org/title/Fprint).

## Installation

From the plugin browser in DMS Settings → Plugins, or:

```sh
dms plugins install fingerprint
```

Manually:

```sh
git clone https://github.com/GlennMm/dms-fingerprint ~/.config/DankMaterialShell/plugins/fingerprint
```

Then enable it in Settings → Plugins, and add the **Fingerprint** widget to your DankBar or Control Center.

## How it works

The plugin runs the fprintd command-line tools (`fprintd-list`, `fprintd-enroll`, `fprintd-verify`, `fprintd-delete`) for the current user and parses their output. Enrolling and deleting your own fingers is allowed by fprintd's default polkit rules for an active local session, so no password prompt is needed.

## License

MIT
