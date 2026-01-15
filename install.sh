#!/bin/bash
#
# Installer for ITE 8233 LED Bar Controller
#

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
INSTALL_DIR="/usr/local/bin"
SCRIPT_NAME="ledbar"
ALT_SCRIPT_NAME="ledbar-ite8233"

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
NC='\033[0m' # No Color

info() {
    echo -e "${GREEN}[INFO]${NC} $1"
}

warn() {
    echo -e "${YELLOW}[WARN]${NC} $1"
}

error() {
    echo -e "${RED}[ERROR]${NC} $1"
    exit 1
}

# Check if running as root
check_root() {
    if [[ $EUID -ne 0 ]]; then
        error "This script must be run as root (use sudo)"
    fi
}

# Detect package manager
detect_package_manager() {
    if command -v apt &> /dev/null; then
        echo "apt"
    elif command -v dnf &> /dev/null; then
        echo "dnf"
    elif command -v pacman &> /dev/null; then
        echo "pacman"
    else
        echo "unknown"
    fi
}

# Check if a Python package is installed
python_package_installed() {
    python3 -c "import $1" 2>/dev/null
}

# Install pyusb dependency
install_pyusb() {
    if python_package_installed "usb"; then
        info "pyusb is already installed"
        return 0
    fi

    info "Installing pyusb..."

    local pkg_manager=$(detect_package_manager)

    case $pkg_manager in
        apt)
            # Try system package first (preferred on Debian/Ubuntu/Mint)
            if apt-cache show python3-usb &> /dev/null; then
                info "Installing python3-usb via apt..."
                apt-get update -qq
                apt-get install -y python3-usb
            else
                # Fall back to pipx
                install_with_pipx "pyusb"
            fi
            ;;
        dnf)
            if dnf info python3-pyusb &> /dev/null 2>&1; then
                info "Installing python3-pyusb via dnf..."
                dnf install -y python3-pyusb
            else
                install_with_pipx "pyusb"
            fi
            ;;
        pacman)
            info "Installing python-pyusb via pacman..."
            pacman -S --noconfirm python-pyusb
            ;;
        *)
            install_with_pipx "pyusb"
            ;;
    esac

    # Verify installation
    if ! python_package_installed "usb"; then
        error "Failed to install pyusb"
    fi

    info "pyusb installed successfully"
}

# Install package with pipx (or pip as last resort)
install_with_pipx() {
    local package=$1

    # Check if pipx is available
    if command -v pipx &> /dev/null; then
        info "Installing $package via pipx..."
        # pipx is for applications, not libraries - use pip instead but warn
        warn "pipx is for applications, falling back to pip for library"
    fi

    # For libraries, we need pip or system package
    # Try to install pip if not present
    if ! command -v pip3 &> /dev/null; then
        local pkg_manager=$(detect_package_manager)
        case $pkg_manager in
            apt)
                info "Installing pip3..."
                apt-get install -y python3-pip
                ;;
            dnf)
                dnf install -y python3-pip
                ;;
            pacman)
                pacman -S --noconfirm python-pip
                ;;
        esac
    fi

    if command -v pip3 &> /dev/null; then
        info "Installing $package via pip3..."
        pip3 install --break-system-packages "$package" 2>/dev/null || pip3 install "$package"
    else
        error "Cannot install $package: no package manager available"
    fi
}

# Install the script
install_script() {
    local target="$INSTALL_DIR/$SCRIPT_NAME"

    # Check if ledbar already exists and is different
    if [[ -f "$target" ]]; then
        # Check if it's our script
        if grep -q "ITE 8233" "$target" 2>/dev/null; then
            info "Updating existing ledbar installation..."
        else
            warn "ledbar already exists (different tool), installing as $ALT_SCRIPT_NAME"
            target="$INSTALL_DIR/$ALT_SCRIPT_NAME"
        fi
    fi

    info "Installing to $target..."
    cp "$SCRIPT_DIR/ledbar" "$target"
    chmod +x "$target"

    info "Installed successfully: $target"
}

# Install udev rules for non-root access
install_udev_rules() {
    local rules_file="/etc/udev/rules.d/99-ite8233-ledbar.rules"

    if [[ -f "$rules_file" ]]; then
        info "udev rules already exist"
        return 0
    fi

    info "Installing udev rules for non-root access..."

    cat > "$rules_file" << 'EOF'
# ITE 8233 LED Bar - allow non-root access
SUBSYSTEM=="usb", ATTR{idVendor}=="048d", ATTR{idProduct}=="7000", MODE="0666"
SUBSYSTEM=="usb", ATTR{idVendor}=="048d", ATTR{idProduct}=="7001", MODE="0666"
EOF

    udevadm control --reload-rules
    udevadm trigger

    info "udev rules installed - you may need to reconnect the device"
}

# Main
main() {
    echo "========================================"
    echo " ITE 8233 LED Bar Controller Installer"
    echo "========================================"
    echo

    check_root

    info "Checking dependencies..."
    install_pyusb

    info "Installing script..."
    install_script

    info "Setting up udev rules..."
    install_udev_rules

    echo
    echo "========================================"
    echo " Installation complete!"
    echo "========================================"
    echo
    echo "Usage:"
    echo "  ledbar color red"
    echo "  ledbar palette rainbow"
    echo "  ledbar effect breathing"
    echo "  ledbar --help"
    echo
}

main "$@"
