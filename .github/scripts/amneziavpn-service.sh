#!/bin/sh

# Install, update, or remove the AmneziaVPN system service using the files
# bundled in the AnyLinux AppImage. This script is executed as root (directly
# or through pkexec/lxqt-sudo/run0) from a temporary staging directory.
#
# The AmneziaVPN daemon (AmneziaVPN-service) serves its local IPC socket to
# every local user (QLocalServer WorldAccessOption on
# /var/run/amneziavpn/daemon.socket, directory chmod 0777), so no per-client
# authorization drop-in is needed.

set -eu
umask 022

marker=/var/lib/AmneziaVPN/.amneziavpn-appimage-version
unit_dir=/usr/lib/systemd/system
unit_file=$unit_dir/AmneziaVPN.service
alt_unit_file=/etc/systemd/system/AmneziaVPN.service
bin_dir=/usr/lib/AmneziaVPN
data_dir=/var/lib/AmneziaVPN

# Files the service resolves relative to its own binary directory
# (applicationDirPath) or that the unit references directly. The daemon
# is a Qt 6 application (RUNPATH "$ORIGIN:$ORIGIN/../lib") that needs its
# Qt/ICU closure next to it because it runs outside the AppImage.
SERVICE_FILES="AmneziaVPN-service amneziawg-go openvpn tun2socks update-resolv-conf.sh geoip.dat geosite.dat libcrypto.so.3 libssl.so.3 libQt6Widgets.so.6 libQt6RemoteObjects.so.6 libQt6Core5Compat.so.6 libQt6Network.so.6 libQt6DBus.so.6 libQt6Gui.so.6 libQt6Core.so.6 libicui18n.so.73 libicuuc.so.73 libicudata.so.73"

die() {
	printf 'AmneziaVPN: %s\n' "$*" >&2
	exit 1
}

require_root() {
	[ "$(id -u)" = 0 ] || die "must be run as root"
}

has_foreign_service() {
	# Never overwrite an administrator or distribution package unit in /etc.
	[ -f "$alt_unit_file" ] && return 0
	# A unit in /usr/lib without our marker belongs to a distro package.
	[ -f "$unit_file" ] && [ ! -f "$marker" ] && return 0
	return 1
}

require_systemd() {
	command -v systemctl >/dev/null 2>&1 || die "systemctl is required to manage the AmneziaVPN service"
	[ -d /run/systemd/system ] || die "systemd is not running on this system"
}

cmd=${1:-}
src=${2:-}
version=${3:-}

case "$cmd" in
install)
	require_root
	[ -n "$src" ] && [ -d "$src" ] || die "missing payload staging directory"
	[ -n "$version" ] || die "missing version"

	case "$version" in
		*[!A-Za-z0-9._+-]*) die "invalid version: $version" ;;
	esac

	for f in $SERVICE_FILES; do
		[ -f "$src/$f" ] || die "missing bundled file: $f"
	done
	[ -f "$src/AmneziaVPN.service" ] || die "missing bundled file: AmneziaVPN.service"

	if has_foreign_service; then
		die "an AmneziaVPN system service that was not installed by this AppImage already exists. Remove the distribution package or its unit before installing the AppImage-managed service."
	fi

	require_systemd

	# Stop any previous AppImage-managed service before replacing its files.
	systemctl stop AmneziaVPN.service >/dev/null 2>&1 || :

	install -d -m755 "$bin_dir"
	for f in $SERVICE_FILES; do
		install -m755 "$src/$f" "$bin_dir/$f"
	done
	# update-resolv-conf.sh is referenced through the service directory.
	chmod 755 "$bin_dir/update-resolv-conf.sh"

	# Seed the service data directory without overwriting existing state.
	install -d -m755 "$data_dir"

	install -d -m755 "$unit_dir"
	install -m644 "$src/AmneziaVPN.service" "$unit_file"

	printf '%s\n' "$version" > "$marker"
	chmod 644 "$marker"

	if ! systemctl daemon-reload; then
		rm -f "$marker" "$unit_file"
		die "failed to reload the systemd manager configuration"
	fi
	if ! systemctl enable AmneziaVPN.service >/dev/null; then
		rm -f "$marker" "$unit_file"
		die "failed to enable AmneziaVPN.service"
	fi

	if systemctl restart AmneziaVPN.service >/dev/null 2>&1 || \
	   systemctl start AmneziaVPN.service >/dev/null 2>&1; then
		echo "AmneziaVPN ${version} system service installed and started."
	else
		echo "AmneziaVPN ${version} system service installed, but it could not be started." >&2
		echo "Start it from the AmneziaVPN client or inspect: systemctl status AmneziaVPN.service" >&2
	fi
	;;

uninstall)
	if [ ! -f "$marker" ]; then
		echo "No AppImage-managed AmneziaVPN system service installation was found."
		exit 0
	fi

	require_root
	require_systemd

	systemctl disable --now AmneziaVPN.service >/dev/null 2>&1 || :
	rm -f "$unit_file"
	rm -rf -- "$bin_dir"
	rm -f "$marker"
	systemctl daemon-reload >/dev/null 2>&1 || :
	systemctl reset-failed AmneziaVPN.service >/dev/null 2>&1 || :

	echo "AmneziaVPN AppImage-managed system service removed."
	echo "Service data in $data_dir was kept."
	;;

purge)
	require_root

	if has_foreign_service; then
		die "an AmneziaVPN system service that was not installed by this AppImage exists. Remove the distribution package or its unit before purging AppImage leftovers."
	fi

	if command -v systemctl >/dev/null 2>&1 && [ -d /run/systemd/system ]; then
		systemctl disable --now AmneziaVPN.service >/dev/null 2>&1 || :
	fi

	rm -f "$unit_file"
	rm -rf -- "$bin_dir" "$data_dir"

	if command -v systemctl >/dev/null 2>&1 && [ -d /run/systemd/system ]; then
		systemctl daemon-reload >/dev/null 2>&1 || :
		systemctl reset-failed AmneziaVPN.service >/dev/null 2>&1 || :
	fi

	echo "Removed all AppImage-managed AmneziaVPN service files and data."
	;;

*)
	die "usage: $0 install <staging-dir> <version> | uninstall | purge"
	;;
esac