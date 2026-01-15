# ITE 8233 LED Bar Controller

A Linux command-line tool for controlling the ITE 8233 LED bar found on Tongfang/XMG gaming laptops.

## Supported Hardware

- **Device**: ITE 8233 (USB IDs `048d:7000`, `048d:7001`, or any with "8233" in product string)
- **Found in**: Tongfang GM5IX7A, XMG laptops, and similar

## Installation

### Quick Install

```bash
sudo ./install.sh
```

This will:
- Install dependencies (python3-usb via system package manager when possible)
- Install the `ledbar` command to `/usr/local/bin/`
- Set up udev rules for non-root access

If `ledbar` already exists from another tool, it installs as `ledbar-ite8233` instead.

### Manual Installation

#### Dependencies

On Debian/Ubuntu/Mint:
```bash
sudo apt install python3-usb
```

On Fedora:
```bash
sudo dnf install python3-pyusb
```

On Arch:
```bash
sudo pacman -S python-pyusb
```

#### Install the script

```bash
sudo cp ledbar /usr/local/bin/
sudo chmod +x /usr/local/bin/ledbar
```

#### Udev rules (for non-root access)

Create `/etc/udev/rules.d/99-ite8233-ledbar.rules`:

```
SUBSYSTEM=="usb", ATTR{idVendor}=="048d", ATTR{idProduct}=="7000", MODE="0666"
SUBSYSTEM=="usb", ATTR{idVendor}=="048d", ATTR{idProduct}=="7001", MODE="0666"
```

Then reload udev:

```bash
sudo udevadm control --reload-rules
sudo udevadm trigger
```

## Usage

```bash
# Turn on/off
ledbar on
ledbar off

# Set single static color
ledbar color red
ledbar color "#ff5500"

# Set color palette with effect
ledbar palette rainbow
ledbar palette fire
ledbar palette red,green,blue

# Change effect
ledbar effect breathing
ledbar effect wave
ledbar effect impact
ledbar effect raindrop

# Adjust brightness (0-100)
ledbar brightness 75

# Adjust animation speed (1-10)
ledbar speed 5

# Combine palette with specific effect
ledbar palette rainbow -e wave

# Show device status
ledbar status
```

## How It Works

The LED bar uses a palette-based system:

1. You define a color palette (up to 9 colors)
2. Choose an effect that cycles through the palette
3. The chip's built-in algorithm handles the animation

This means you cannot address individual physical LEDs directly - the chip controls the animation pattern internally.

## Available Options

### Colors
`red`, `orange`, `yellow`, `green`, `cyan`, `blue`, `purple`, `magenta`, `pink`, `white`, `warm`, `cool`

Or use hex codes: `#ff5500`, `#00ff88`

### Preset Palettes
- `rainbow` - Full spectrum
- `fire` - Red/orange/yellow
- `ice` - Blue/cyan shades
- `forest` - Green shades

### Effects
- `static` - Solid color (uses first palette color)
- `breathing` - Fades through palette colors
- `wave` - Wave animation
- `impact` - Impact/reactive effect
- `raindrop` - Raindrop animation

## Protocol Documentation

The device uses USB HID SET_REPORT control transfers with 8-byte reports:

| Command | Format | Description |
|---------|--------|-------------|
| `0x08`  | `08 22 EE SS BB NN 00 00` | Set effect (EE=effect, SS=speed, BB=brightness, NN=palette size) |
| `0x12`  | `12 00 03 00 00 00 00 00` | State sync |
| `0x14`  | `14 02 NN RR GG BB 00 00` | Set palette color (NN=index 1-9, RGB values) |
| `0x1a`  | `1a 02 ...` | Init/config |

Effect codes: `01`=static, `02`=breathing, `03`=wave, `04`=impact, `06`=raindrop

## License

MIT License
