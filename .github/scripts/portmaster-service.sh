#!/bin/sh

# Install, update, or remove the Portmaster system service using the files
# bundled in the AnyLinux AppImage. This script is executed as root (directly
# or through pkexec/lxqt-sudo/run0) from a temporary staging directory.

set -eu
umask 022

marker=/var/lib/portmaster/.portmaster-appimage-version
client_marker=/var/lib/portmaster/.portmaster-appimage-client
unit_dir=/usr/lib/systemd/system
unit_file=$unit_dir/portmaster.service
alt_unit_file=/etc/systemd/system/portmaster.service
dropin_dir=/etc/systemd/system/portmaster.service.d
dropin_file=$dropin_dir/10-portmaster-appimage-client.conf
default_file=/etc/default/portmaster
bin_dir=/usr/lib/portmaster
data_dir=/var/lib/portmaster
intel_dir=$data_dir/intel

die() {
	printf 'Portmaster: %s\n' "$*" >&2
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
	command -v systemctl >/dev/null 2>&1 || die "systemctl is required to manage the Portmaster service"
	[ -d /run/systemd/system ] || die "systemd is not running on this system"
}

quote_systemd_arg() {
	_escaped=$(printf '%s' "$1" | sed \
		-e 's/[\\"]/\\&/g' \
		-e 's/%/%%/g' \
		-e 's/\$/$$/g')
	printf '"%s"' "$_escaped"
}

cmd=${1:-}
src=${2:-}
version=${3:-}
allowed_client=${4:-}

case "$cmd" in
install)
	require_root
	[ -n "$src" ] && [ -d "$src" ] || die "missing payload staging directory"
	[ -n "$version" ] || die "missing version"

	case "$version" in
		*[!A-Za-z0-9._+-]*) die "invalid version: $version" ;;
	esac

	if [ -n "$allowed_client" ]; then
		case "$allowed_client" in
			/*) ;;
			*) die "allowed client path must be absolute: $allowed_client" ;;
		esac
		_newline='
'
		case "$allowed_client" in
			*"$_newline"*|*"$(printf '\r')"*) die "invalid allowed client path" ;;
		esac
	fi
	for f in portmaster-core portmaster.zip assets.zip portmaster.service; do
		[ -f "$src/$f" ] || die "missing bundled file: $f"
	done

	if has_foreign_service; then
		die "a Portmaster system service that was not installed by this AppImage already exists. Remove the distribution package or its unit before installing the AppImage-managed service."
	fi

	require_systemd

	# Stop any previous AppImage-managed service before replacing its files.
	systemctl stop portmaster.service >/dev/null 2>&1 || :

	install -d -m755 "$bin_dir"
	# Drop any previous binary update index so the core rescans the files
	# installed from this AppImage instead of trusting stale metadata.
	rm -f "$bin_dir/index.json"
	install -m755 "$src/portmaster-core" "$bin_dir/portmaster-core"
	install -m644 "$src/portmaster.zip" "$bin_dir/portmaster.zip"
	install -m644 "$src/assets.zip" "$bin_dir/assets.zip"

	# Seed the initial intelligence data without overwriting data that the
	# core has already updated or that belongs to an existing installation.
	install -d -m755 "$data_dir" "$intel_dir"
	if [ -d "$src/intel" ]; then
		for f in "$src"/intel/*; do
			[ -f "$f" ] || continue
			dest=$intel_dir/${f##*/}
			[ -e "$dest" ] || install -m644 "$f" "$dest"
		done
	fi

	install -d -m755 "$unit_dir"
	install -m644 "$src/portmaster.service" "$unit_file"

	# The UI runs from a per-launch /tmp/.mount_* directory, while the core
	# only authorizes clients under /usr/lib/portmaster by default. Allow the
	# caller's AppImage path (the UI process's parent) through --allowed-clients
	# without modifying the packaged unit template.
	if [ -n "$allowed_client" ]; then
		install -d -m755 "$dropin_dir"
		_quoted_client=$(quote_systemd_arg "$allowed_client")
		cat > "$dropin_file" <<EOF
[Service]
ExecStart=
ExecStart=/usr/lib/portmaster/portmaster-core --log=\${LOGLEVEL} --log-dir=/var/lib/portmaster/log --allowed-clients=${_quoted_client}
EOF
		chmod 644 "$dropin_file"
		printf '%s\n' "$allowed_client" > "$client_marker"
		chmod 644 "$client_marker"
	else
		rm -f "$dropin_file" "$client_marker"
		rmdir "$dropin_dir" 2>/dev/null || :
	fi

	printf '%s\n' "$version" > "$marker"
	chmod 644 "$marker"

	if ! systemctl daemon-reload; then
		rm -f "$marker" "$unit_file" "$dropin_file" "$client_marker"
		die "failed to reload the systemd manager configuration"
	fi
	if ! systemctl enable portmaster.service >/dev/null; then
		rm -f "$marker" "$unit_file" "$dropin_file" "$client_marker"
		die "failed to enable portmaster.service"
	fi

	if systemctl restart portmaster.service >/dev/null 2>&1 || \
	   systemctl start portmaster.service >/dev/null 2>&1; then
		echo "Portmaster ${version} system service installed and started."
	else
		echo "Portmaster ${version} system service installed, but it could not be started." >&2
		echo "Start it from the Portmaster UI or inspect: systemctl status portmaster.service" >&2
	fi
	;;

uninstall)
	if [ ! -f "$marker" ]; then
		echo "No AppImage-managed Portmaster system service installation was found."
		exit 0
	fi

	require_root
	require_systemd

	systemctl disable --now portmaster.service >/dev/null 2>&1 || :
	rm -f "$unit_file" "$dropin_file" "$client_marker"
	rmdir "$dropin_dir" 2>/dev/null || :
	rm -rf -- "$bin_dir"
	rm -f "$marker"
	systemctl daemon-reload >/dev/null 2>&1 || :
	systemctl reset-failed portmaster.service >/dev/null 2>&1 || :

	echo "Portmaster AppImage-managed system service removed."
	echo "Configuration and data in $data_dir were kept."
	;;

purge)
	require_root

	if has_foreign_service; then
		die "a Portmaster system service that was not installed by this AppImage exists. Remove the distribution package or its unit before purging AppImage leftovers."
	fi

	if command -v systemctl >/dev/null 2>&1 && [ -d /run/systemd/system ]; then
		systemctl disable --now portmaster.service >/dev/null 2>&1 || :
	fi

	rm -f "$unit_file" "$dropin_file" "$client_marker" "$default_file"
	rmdir "$dropin_dir" 2>/dev/null || :
	rm -rf -- "$bin_dir" "$data_dir"

	if command -v systemctl >/dev/null 2>&1 && [ -d /run/systemd/system ]; then
		systemctl daemon-reload >/dev/null 2>&1 || :
		systemctl reset-failed portmaster.service >/dev/null 2>&1 || :
	fi

	echo "Removed all AppImage-managed Portmaster service files, configuration, and data."
	;;

*)
	die "usage: $0 install <staging-dir> <version> [allowed-client] | uninstall | purge"
	;;
esac
