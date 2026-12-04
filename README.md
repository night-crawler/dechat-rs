# dechat-rs

`dechat-rs` is a tool written in Rust, aimed at reducing keyboard chatter / debouncing.

Features:

- Customizable throttling timeouts for multiple keys or key ranges.
- Enhanced handling for repeated chatter scenarios.

Most de-chatter solutions simply block the next input if it matches the previous key code and immediately forget that
key if it was released. However, that approach doesn't always cut it. There are often cases of multiple subsequent
bounces, like in "retr**t**ack", "plau**l**sible", "pottery**y**", etc.

This approach ensures that no key code repeats within a predefined time frame.

## Installation

### Nix (x86_64 and aarch64 Linux)

With Nix flakes enabled, run the CLI without installing it:

```bash
nix run github:night-crawler/dechat-rs -- --help
```

From a checkout, build the binary and list input devices, or enter the Rust development shell:

```bash
nix build
sudo ./result/bin/dechat-rs list
nix develop
```

### NixOS: run at boot

Add `inputs.dechat-rs.url = "github:night-crawler/dechat-rs";` to your
system flake. Include the following entry in your host's `nixosSystem.modules` list
(with `inputs` in scope), example:

```nix
{
  imports = [ inputs.dechat-rs.nixosModules.default ];
  services.dechat-rs = {
    enable = true;
    deviceName = "Framework Laptop 16 Keyboard Module - ANSI Keyboard";
    timeouts = [ "0:240:50" ];
  };
}
```

## Latest Debian releases (GitHub releases)

```bash
curl https://api.github.com/repos/night-crawler/dechat-rs/releases/latest | \
  jq '.assets[] | select(.name | contains("deb")) | .browser_download_url' | \
  tr -d \" | \
  wget -qi -
sudo dpkg -i dechat-rs_*.deb
```

## Latest Arch Linux releases (GitHub releases)

```bash
curl https://api.github.com/repos/night-crawler/dechat-rs/releases/latest | \
  jq '.assets[] | select(.name | contains("pkg.tar.zst")) | .browser_download_url' | \
  tr -d \" | \
  wget -qi -
sudo pacman -U dechat-rs-*.pkg.tar.zst
````

## From sources (arch)

Install rust:

```bash
curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | sh
```

Install [cargo-arch](https://github.com/wdv4758h/cargo-arch)

```bash
cargo install cargo-arch
```

Checkout the repository:

```bash
git clone https://github.com/night-crawler/dechat-rs/
cd dechat-rs
````

Run build:

```bash
cargo arch
```

Install the package:

```bash
sudo pacman -U dechat-rs-*.pkg.tar.zst
```

---

## Automated Configuration (Wizard)

If you prefer an interactive wizard to configure systemd services without manual editing, use the included `dechat-manager.sh` script. This script handles device detection, debounce testing, and persistent service creation for you.

👉 **[Check out the Manager Guide (MANAGER.md)](MANAGER.md)**

---

## Usage

Root access is required.

### List devices

Devices are sorted by bus, vendor, product, version, name, and path for consistent order.

```bash
Usage: dechat-rs list [OPTIONS]

Options:
  -p, --path           Show the path to the input device (default unless -P, -n or -i is given)
  -P, --physical-path  Show the physical path to the input device (default unless -p, -n or -i is given)
  -n, --name           Show the name of the input device
  -i, --id             Show the bus, vendor, product, and version of the input device
  -k, --keys           Show all keys supported by the input device
  -a, --all            Enable all flags: (-Ppnik)
  -h, --help           Print help
  -V, --version        Print version
```

List all devices:

```bash
sudo dechat-rs list
```

```
path=/dev/input/event9 physical_path=ALSA
path=/dev/input/event11 physical_path=ALSA
path=/dev/input/event10 physical_path=ALSA
path=/dev/input/event4 physical_path=usb-0000:04:00.3-3/input0
path=/dev/input/event5 physical_path=usb-0000:04:00.3-3/input2
path=/dev/input/event12 physical_path=?
```

List all devices with names and supported keys:

```bash
sudo dechat-rs list -Ppnik
# or
sudo dechat-rs list -a
```

```
path=/dev/input/event3 physical_path=LNXVIDEO/video/input0 name=Video Bus bus=Host bus_id=0x19 vendor=0x0 product=0x6 version=0x0
        Keys: KEY_BRIGHTNESSDOWN=224, KEY_BRIGHTNESSUP=225, KEY_SWITCHVIDEOMODE=227, KEY_VIDEO_NEXT=241, KEY_VIDEO_PREV=242, KEY_BRIGHTNESS_CYCLE=243, KEY_BRIGHTNESS_AUTO=244, KEY_DISPLAY_OFF=245
path=/dev/input/event6 physical_path=asus-wireless/input0 name=Asus Wireless Radio Control bus=Host bus_id=0x19 vendor=0x1043 product=0x0 version=0x0
        Keys: KEY_RFKILL=247
```

### Start de-chattering

To de-chatter a specific device, use filters based on the device name.
If multiple devices share a name, use these filters for distinction:

- `s:` - starts with (i.e. `de-chatter -t 0:1000:70 -n s:'Asus Keyboard' -P 'usb-0000:04:00.3-3/input2'`)
- `e:` - ends with
- `c:` - contains
- no prefix - equals

Repeated filters must all match.

If filters aren't sufficient, use `--index` or `-i` to select by device index as shown in the de-chatter sub-command
output:

```bash
sudo dechat-rs de-chatter -t 0:1000:70 -n s:'Asus'
[2024-01-30T17:18:43Z INFO  dechat_rs::execute] A device with index=0 after applying filters: Asus Keyboard usb-0000:04:00.3-3/input0 [/dev/input/event4]
[2024-01-30T17:18:43Z INFO  dechat_rs::execute] A device with index=1 after applying filters: Asus Keyboard usb-0000:04:00.3-3/input2 [/dev/input/event5]
[2024-01-30T17:18:43Z INFO  dechat_rs::execute] A device with index=2 after applying filters: Asus WMI hotkeys asus-nb-wmi/input0 [/dev/input/event8]
[2024-01-30T17:18:43Z INFO  dechat_rs::execute] A device with index=3 after applying filters: Asus Wireless Radio Control asus-wireless/input0 [/dev/input/event6]
```

Pass throttling timeouts with key codes to filter. Format: `start_code_inclusive:end_code_inclusive:timeout`, e.g.:

```bash
sudo -E dechat-rs de-chatter -t 0:1000:70 -n 'Asus Keyboard' -P 'usb-0000:04:00.3-3/input2'
```

If the specified range is too large, it will be adjusted to the maximum supported range.

The tool has two rules for each key:

- A press that comes within the timeout after the release is dropped.
- A release that comes within the timeout after the press is delayed until the timeout is over, or until you press
  another key. If the key goes down again while the release waits, it was a bounce, and the key just stays pressed.

So you can still hold a key that chatters on the way down. The price is that a very quick tap lasts as long as the
timeout.

Periodically, the tool will display statistics about the number of throttled key presses:

```
[2024-01-30T16:58:33Z INFO  dechat_rs::key_filter] Throttled: KEY_BACKSPACE:14x13, KEY_E:18x2, KEY_Y:21x2, KEY_O:24x2, KEY_ENTER:28x10, KEY_LEFTCTRL:29x135, KEY_LEFTSHIFT:42x73, KEY_N:49x2, KEY_LEFTALT:56x6, KEY_UP:103x44, KEY_LEFT:105x10, KEY_RIGHT:106x19, KEY_DOWN:108x223
```

The `LOG_LEVEL` environment variable sets the log level (`info` by default).
With `LOG_LEVEL=debug` the tool logs every throttled key press with its key code as it happens.
This helps you pick the timeouts, but everyone who can read the log sees a part of what you type.

### Systemd service

Copy the dechat-rs service unit to the systemd directory:

```bash
sudo curl https://raw.githubusercontent.com/night-crawler/dechat-rs/main/dechat.service -o /lib/systemd/system/dechat.service
```

Or create a new file with the following content:

```
[Unit]
Description=Keyboard DeChattering Service

[Service]
ExecStart=/usr/bin/dechat-rs de-chatter -t 0:1000:70 -n s:'Asus Keyboard' -P 'usb-0000:04:00.3-3/input2'

Restart=always
RestartSec=10

[Install]
WantedBy=multi-user.target
```

Find out the right keyboard you are using and edit the service file accordingly:

```bash
sudo systemctl edit dechat.service
```

Run de-chattering:

```bash
sudo systemctl enable dechat --now
```

Check if the service is running:

```bash
sudo systemctl status dechat
```

```bash
journalctl -xefu dechat.service
```

### Udev

TODO
