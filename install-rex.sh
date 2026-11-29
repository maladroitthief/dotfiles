#!/bin/sh
# Install Rex on Linux or FreeBSD.
#
# The quickest way to install Rex is to pipe this script to sh:
#
#   curl -fsSL https://pkgs.superlogical.com/rex/install.sh | sh
#
# To pass options, add `-s --` before them:
#
#   curl -fsSL https://pkgs.superlogical.com/rex/install.sh | sh -s -- --channel preview
#
# On Debian, Ubuntu, RHEL, Fedora, Rocky, Alma, Amazon Linux 2023, openSUSE, Alpine, and Arch
# Linux, the script adds the Rex package repository to the system package manager and
# installs the `rex` package from it. Most distributions built on one of these, such as Linux
# Mint or Manjaro, work the same way. Future Rex updates then arrive with your normal system
# updates. One exception is Omarchy, which is built on Arch. It wants every system upgrade to
# go through `omarchy update`, so there the script installs Rex and upgrades nothing else.
# `omarchy update` then keeps Rex up to date.
#
# Debian, Ubuntu, and Fedora also have an unrelated package named rex: (R)?ex, a Perl
# automation framework. On Debian and Ubuntu, the script makes apt install Rex instead, and
# replaces (R)?ex if it is installed. On Fedora, (R)?ex is named Rex, and the script asks you
# to remove it first.
#
# Other distributions, such as NixOS, have their own ways to install Rex. On those, the script
# explains the options and exits. Pass --tarball to install just the rex binary into
# /usr/local/bin instead. That works on musl distributions too.
#
# Amazon Linux 2 gets the --tarball install without being asked. The Rex package does not
# work with its old rpm and systemd, and it reached the end of its support in 2026, so the
# script installs only the binary and says why. You get no systemd services and no login
# server there. Run the script again to update Rex.
#
# Image-based systems also get only the binary. These are Fedora Silverblue, Kinoite, and
# CoreOS, and Universal Blue's Bluefin, Bazzite, and Aurora. They keep /usr read-only, so dnf
# cannot install any package there. The script says why before it starts:
#
#   notice: Fedora CoreOS 44.20261023.3.1 is an image-based system that keeps /usr
#   read-only, so the rex package cannot be installed here.
#
# Run as an ordinary account, it installs Rex for that account, as --user does below, and needs
# no sudo. Run as root, it installs into /usr/local/bin, as --tarball does, and each account can
# then run `rex server install`. Building your own image from one of these systems with a
# Containerfile is different. That build is not a booted system, so the script installs the rex
# package there as usual. Once the rex package is part of the image, the script installs nothing
# on the booted system, because system updates already keep that rex up to date:
#
#   Rex 0.1.0~preview.17-1 is already installed, from the rex package in this system's image.
#   System updates keep it up to date, so this script installs nothing.
#
# Most containers do not run systemd, even when it is installed, and the Rex services need it.
# There the script still installs Rex, and it ends by naming a command that works without
# systemd:
#
#   Rex is installed. Its services need systemd, which is not running here, as in most
#   containers. Start a Rex server for your account with: rex server start
#
# On Debian and Ubuntu, the script also skips the packages that rex only recommends. Those are
# systemd and the packages it brings with it, which a container without systemd has no use for.
#
# Pass --user to install Rex for your own account, without root or sudo. This works on any
# system where --tarball works, including machines where you cannot use sudo:
#
#   curl -fsSL https://pkgs.superlogical.com/rex/install.sh | sh -s -- --user
#
# The script puts the rex binary in ~/.local/bin, and that is the only place it writes. It
# tells you if ~/.local/bin is not on your PATH yet. If the new rex has the
# `rex server install` command and systemd is running, the script then runs it, and that
# command sets up your own Rex server to start at boot. Releases made before that command
# existed, and systems where systemd is not running, such as most containers, get a message
# that explains how to start a server by hand instead. Run the script again to update Rex. A
# server that is already running keeps the old version until it stops.
#
# To install on a machine without internet access, download the release archive on another
# machine, copy it over, and pass it with --tarball-file. Each channel lists its archives,
# with a download link and a SHA-256 checksum for each one:
#
#   curl -fsSL https://blob.superlogical.com/api/releases/rex/preview
#
# Pick the .tar.gz for the target machine, such as rex-linux-amd64.tar.gz, download its
# "downloadUrl", and check it against its "sha256" with sha256sum. Then, on the target:
#
#   sh install.sh --user --tarball-file rex-linux-amd64.tar.gz
#
# --tarball-file also works without --user. Then it installs into /usr/local/bin, as
# --tarball does.
#
# Rex needs glibc 2.26 or newer. On an older glibc, such as CentOS 7's 2.17, the script stops
# before it changes anything:
#
#   error: CentOS Linux 7 (Core) has glibc 2.17, but Rex needs glibc 2.26 or newer. Nothing
#   was installed or changed.
#
# Minimal container images can lack a command that the script needs. For example, --tarball and
# --user unpack the archive with tar and gzip, and fedora-minimal has no tar. The script looks
# for every command it needs before it changes anything. If some are missing, it names all of
# them, suggests a command that installs them, and stops. It never installs them itself:
#
#   error: this script needs tar and gzip, which this system does not have. Install them, such
#   as with 'dnf install -y tar gzip', then run this script again. Nothing was installed or
#   changed.
#
# On FreeBSD 14 and later, the script adds the Rex repository to pkg and installs the `rex`
# package from it, which comes with rc.d services. FreeBSD does not come with curl, so
# download the script with its own fetch(1) command:
#
#   fetch -o - https://pkgs.superlogical.com/rex/install.sh | sh
#
# Rex is published on three channels: stable, preview, and snapshot. Until the first stable
# release, a first install without --channel uses preview. If the channel cannot be found, the
# script stops with an error. It never tries another channel in its place.
#
# It is safe to run the script again. Without --channel, a later run keeps the channel that
# Rex was installed from. Only --channel moves Rex to another one:
#
#   sh install.sh --channel snapshot   # installs Rex from the snapshot channel
#   sh install.sh                      # later: upgrades Rex, still on snapshot
#   sh install.sh --channel preview    # moves Rex to the preview channel
#
# A run that keeps the channel says so:
#
#   notice: keeping the snapshot channel that Rex was installed from. Pass --channel to
#   switch.
#
# Each run rewrites the Rex repository settings, installs the newest version on the channel,
# keeps your edits to accounts.jsonc (in /etc/rex, or /usr/local/etc/rex on FreeBSD), and
# restarts the Rex services that were running. FreeBSD's pkg cannot restart services, so
# there the script tells you how. The last line says what changed:
#
#   Upgraded Rex from 1.2.0~alpha.213 to 1.2.0~alpha.214.
#
# Moving to another channel can install an older build. The builds of one release sort in
# the same order on every system: snapshots first, then previews, then the release itself.
# So a move from a preview to the snapshot channel goes down, and the script says so:
#
#   Switched Rex to the snapshot channel, and moved it from 1.2.0~preview.3 to
#   1.2.0~alpha.210, an older build.
#
# The versions are written the way the system's package manager writes them. On Fedora and
# openSUSE, for example, each one ends in the package release, as in 1.2.0~alpha.214-1.
#
# The script prints every command that changes the system before running it. Run it with
# --dry-run first to see exactly what it would do. See usage() below for all options.

set -eu

# Where the package repository lives. Every repository URL below is built from this one
# value. Set REX_PACKAGE_HOST to try the script against a test copy of the repository.
PACKAGE_HOST="${REX_PACKAGE_HOST:-pkgs.superlogical.com}"
REPO="https://${PACKAGE_HOST}/rex"

# The file name of the key that signs the Alpine packages. Every apk signature records the
# name of the key that made it, and apk trusts a signature only when /etc/apk/keys holds a
# key saved under exactly that name. So install_apk saves the key as:
#
#   /etc/apk/keys/hello@superlogical.com-33cd23a8.rsa.pub
#
# The same key signs the FreeBSD catalogue. install_pkg downloads it by this name and tells
# pkg to trust its SHA-256.
#
# A script piped to sh cannot read any file beside itself, so the name is written here. The
# publisher (.github/scripts/publish-packages.js) reads this line and refuses to publish the
# script if it names a different key than the one the packages are signed with. Keep it a
# plain assignment on a line of its own, so the publisher can find it.
APK_KEY_NAME=hello@superlogical.com-33cd23a8.rsa.pub

# The oldest glibc that the Linux binaries run on. check_glibc stops the script on anything
# older, before it changes the system.
#
# Without that check, an old system would fail late and leave a mess. The script would add the
# Rex repository first, and only then would the package manager refuse the package, because
# the package depends on a newer glibc. The repository file would stay behind. A --tarball
# install would be worse. It would put a binary in /usr/local/bin that cannot start at all.
#
# The number comes from REX_LINUX_GLIBC in CMakeLists.txt, which sets the glibc the binaries
# are built for. The deb and rpm dependencies in packaging/nfpm/nfpm.yaml repeat it, and
# .github/scripts/packaging-repo.test.js fails if any of the three disagree. Keep it a plain
# assignment on a line of its own, so the test can find it.
GLIBC_MIN=2.26

# Where release archives come from, for --tarball and for FreeBSD releases that have no
# package. They are published here, not in the package repository. Set REX_RELEASES_URL to try
# the script against a test copy of the release server, which may use plain HTTP:
#
#   REX_RELEASES_URL=http://192.168.1.10:8000 sh install.sh --tarball
RELEASES="${REX_RELEASES_URL:-https://blob.superlogical.com}"

# DEFAULT_CHANNEL is the channel for a first install without --channel. A later run keeps the
# channel that Rex was installed from instead. pick_channel explains both rules, and why the
# script never falls back to another channel.
#
# It is preview until the first stable release is published. Then change it to stable, as
# the release runbook in .github/scripts/README.md says. Machines that already run Rex keep
# their channel after the change.
DEFAULT_CHANNEL=preview

CHANNEL=""
TARBALL=0
DRY_RUN=0
# USER_MODE is 1 when --user was given. TARBALL_FILE is the path given to --tarball-file, or
# empty when the script should download the archive. Like --tarball, each of them installs only
# the binary, through install_tarball.
USER_MODE=0
TARBALL_FILE=""

# PKG is the package database that rex_version reads: dpkg, rpm, apk, pacman, or pkg.
# OLD_VERSION is the version of rex that was installed when the script started, or empty on a
# first install. Each install function sets both just before it installs. The message at the
# end compares OLD_VERSION with the version installed afterwards, to tell a first install, an
# upgrade, and a run that changed nothing apart.
PKG=""
OLD_VERSION=""

# OLD_CHANNEL is the channel that Rex was installed from before this run, such as preview, or
# empty on a first install. Where it comes from depends on the install:
#
#   - A package install reads it from the repository file that an earlier run wrote, with
#     note_old_channel.
#   - A binary-only install has no repository file. download_tarball reads it from the
#     version of the rex binary that the run replaces.
#
# pick_channel keeps it when --channel is not given. switching_channel compares it with
# CHANNEL to tell whether this run moves Rex to another channel.
OLD_CHANNEL=""

say() { printf '%s\n' "$*" >&2; }
die() { say "error: $*"; exit 1; }

usage() {
	cat >&2 <<EOF
Install Rex on Linux or FreeBSD. Run it again to upgrade Rex or to switch channels.

Usage: install.sh [options]

Options:
  --channel NAME  Install from a release channel. NAME is one of:
                    stable    tested releases
                    preview   tagged previews of the next release
                    snapshot  a new build of every change to Rex
                  A first install uses $DEFAULT_CHANNEL. A later run keeps the
                  channel Rex was installed from, unless this option names
                  another one.
  --tarball       Install only the rex binary into /usr/local/bin, without a
                  package manager. This works on any distribution with glibc
                  $GLIBC_MIN or newer or with musl, and on FreeBSD, but does not
                  install the services. To update, run the script again.
                  It needs tar and gzip, and says how to install them if
                  either is missing. Amazon Linux 2 always installs this
                  way, and so do image-based systems such as Fedora
                  Silverblue and Bluefin when the script runs as root.
  --user          Install only the rex binary, as --tarball does, but into
                  ~/.local/bin for your own account, without root or sudo.
                  If the new rex has the 'rex server install' command and
                  systemd is running, the script runs it, so your own server
                  starts at boot. Otherwise, as in most containers, the
                  script says how to start a server by hand. To update,
                  run the script again. Image-based systems such as Fedora
                  Silverblue and Bluefin always install this way when the
                  script runs as an ordinary account.
  --tarball-file PATH
                  Install the rex binary from a release archive that is
                  already on this machine, instead of downloading one. Use
                  it on machines without internet access. With --user, it
                  installs into ~/.local/bin, and without it, into
                  /usr/local/bin. The script cannot check the checksum of a
                  file it did not download, so check it yourself first.
                  Each archive's sha256 is in its channel's release list:
                    $RELEASES/api/releases/rex/CHANNEL
  --dry-run       Print every command without running it.
  -h, --help      Show this help.

Environment:
  REX_PACKAGE_HOST  Package repository host (default: pkgs.superlogical.com).
  REX_RELEASES_URL  Release archive server, for --tarball and for FreeBSD
                    releases without a package
                    (default: https://blob.superlogical.com).

Examples:
  # See what the script would do on this machine:
  sh install.sh --dry-run

  # Follow every change to Rex instead of previews:
  sh install.sh --channel snapshot

  # Upgrade now instead of waiting for system updates. This keeps the
  # channel Rex was installed from:
  sh install.sh

  # Install the latest snapshot binary on any distribution:
  sh install.sh --tarball --channel snapshot

  # Install Rex for your account only, without sudo:
  sh install.sh --user

  # The same, from an archive copied to a machine without internet:
  sh install.sh --user --tarball-file ./rex-linux-arm64.tar.gz

  # Install on FreeBSD, which has fetch(1) instead of curl:
  fetch -o - https://$PACKAGE_HOST/rex/install.sh | sh
EOF
}

while [ $# -gt 0 ]; do
	case "$1" in
	--channel) [ $# -ge 2 ] || die "--channel needs a value"; CHANNEL="$2"; shift ;;
	--tarball) TARBALL=1 ;;
	--user) USER_MODE=1 ;;
	--tarball-file)
		[ $# -ge 2 ] || die "--tarball-file needs the path of a release archive"
		TARBALL_FILE="$2"
		shift
		;;
	--dry-run) DRY_RUN=1 ;;
	-h | --help) usage; exit 0 ;;
	*) die "unknown option: $1 (see --help)" ;;
	esac
	shift
done

case "$CHANNEL" in
"" | snapshot | preview | stable) ;;
*) die "unknown channel '$CHANNEL' (want snapshot, preview, or stable)" ;;
esac

# A local archive is the release, so there is no channel to pick. The script goes on without
# one rather than stopping, so a command line that always passes --channel keeps working.
if [ -n "$TARBALL_FILE" ] && [ -n "$CHANNEL" ]; then
	say "notice: --channel does nothing with --tarball-file, which installs the archive it names"
fi

# IMAGE_HOST is 1 on a booted image-based system, such as Fedora Silverblue, Kinoite, or CoreOS,
# or Universal Blue's Bluefin, Bazzite, or Aurora. These systems run from an OS image with a
# read-only /usr, and dnf refuses to install any package there:
#
#   Error: /usr is configured to be read-only. You may be running an image-based or immutable
#   operating system. ...
#
# So the script installs only the binary instead. An ordinary account gets the --user install,
# and root gets the --tarball one. /usr/local/bin is writable for root because these systems
# make /usr/local a link to /var/usrlocal.
#
# The check asks how the system booted, not what it is called. People build their own images
# from these systems with a Containerfile, and inside that build /usr is writable and the rex
# package is the right thing to install. The build sees the same /etc/os-release as the booted
# host, so the name and VARIANT_ID cannot tell the two apart.
#
# ostree creates /run/ostree-booted when it boots a system, and every system above boots through
# ostree. rpm-ostree and toolbx test for the same file. OS images ship /run empty, so a
# Containerfile build never has it.
#
# The script does not test whether /usr is mounted read-only, for two reasons:
#
#   - `rpm-ostree usroverlay` makes /usr writable until the next boot. A package installed then
#     would be gone after a reboot. The marker is still there, so the script still installs a
#     binary that lasts.
#   - Some ordinary systems keep /usr read-only and have their package manager remount it for
#     each upgrade. A test on the mount would turn them away from a package that works there.
#
# --user, --tarball, and --tarball-file already install only the binary, so the check skips
# them, and they work exactly as they do everywhere else.
IMAGE_HOST=0
if [ "$USER_MODE" = 0 ] && [ "$TARBALL" = 0 ] && [ -z "$TARBALL_FILE" ] &&
	[ "$(uname -s)" = Linux ] && [ -e /run/ostree-booted ]; then
	IMAGE_HOST=1
	# This runs before the sudo check below. --user never uses sudo, and setting USER_MODE here
	# keeps that check from stopping an account that has none.
	if [ "$(id -u)" = 0 ]; then
		TARBALL=1
	else
		USER_MODE=1
	fi
fi

# BIN_DIR is where install_tarball puts the rex binary. --user needs HOME to find it. The check
# is here because, without it, set -u would stop the script with a confusing message about an
# unbound variable.
BIN_DIR=/usr/local/bin
if [ "$USER_MODE" = 1 ]; then
	[ -n "${HOME:-}" ] || die "--user installs into ~/.local/bin, but HOME is not set"
	BIN_DIR="$HOME/.local/bin"
fi

# run prints a command, then runs it unless this is a dry run. Every change to the system
# goes through run or put_file, which is what makes --dry-run output complete.
#
#   run $SUDO apt-get update
run() {
	say "+ $*"
	[ "$DRY_RUN" = 1 ] || "$@"
}

# put_file writes its standard input to a file owned by root. A dry run prints the contents
# instead.
#
#   echo "hello" | put_file /etc/example.conf 0644
put_file() {
	if [ "$DRY_RUN" = 1 ]; then
		say "+ write $1 (mode $2):"
		sed 's/^/|   /' >&2
		return
	fi
	say "+ write $1"
	tmp=$(mktemp)
	cat >"$tmp"
	$SUDO install -m "$2" "$tmp" "$1"
	rm -f "$tmp"
}

# make_dirs creates each directory it names, along with any missing parents, all owned by
# root with mode 0755 so that every user can read them.
#
# `install -d -m 0755` alone isn't enough. It sets the mode only on the directories it names,
# and creates missing parents with the caller's umask, which sudo keeps. Under umask 077, a
# new /usr/local/etc/pkg would be readable only by root, and pkg run without root could no
# longer read the Rex repository. So make_dirs names each missing parent as well. Parents
# that already exist keep their mode, because they may hold other programs' files.
#
#   make_dirs /usr/local/etc/pkg/repos
#   # On a system without /usr/local/etc/pkg, this runs:
#   #   install -d -m 0755 /usr/local/etc/pkg /usr/local/etc/pkg/repos
make_dirs() {
	for dir in "$@"; do
		# dir itself is always named, so an existing one still gets mode 0755.
		missing=$dir
		parent=$(dirname "$dir")
		while [ ! -d "$parent" ]; do
			missing="$parent $missing"
			parent=$(dirname "$parent")
		done
		# The paths are the script's own and have no spaces, so $missing splits safely.
		# shellcheck disable=SC2086
		run $SUDO install -d -m 0755 $missing
	done
}

# append_line adds a line to the end of a file owned by root. If the file already has that
# exact line, it does nothing, so running the script again never adds the line twice. A dry
# run prints the line instead of adding it.
#
#   append_line /etc/pacman.conf "Include = /etc/pacman.d/rex.conf"
append_line() {
	! grep -qxF -- "$2" "$1" 2>/dev/null || return 0
	say "+ append to $1: $2"
	[ "$DRY_RUN" = 1 ] || printf '%s\n' "$2" | $SUDO tee -a "$1" >/dev/null
}

# --user writes only to the caller's home directory, so it never needs sudo. That is what lets it
# work where sudo is missing, or where the account is not allowed to use it.
SUDO=""
if [ "$USER_MODE" = 0 ] && [ "$(id -u)" != 0 ]; then
	command -v sudo >/dev/null 2>&1 || die "run as root, or install sudo"
	SUDO=sudo
fi

# rex_version prints the version of the installed rex package, or nothing if rex is not
# installed. Set PKG first to choose which package database to read.
#
#   PKG=rpm
#   OLD_VERSION=$(rex_version)   # 1.2.0~alpha.214-1
#
# Set PKG on a line of its own, as above. Writing both on one line,
# `PKG=rpm OLD_VERSION=$(rex_version)`, works in dash and bash, which make the assignments from
# left to right. FreeBSD's sh works out the value of every assignment on the line before it
# makes any of them, so there rex_version would run with PKG still empty.
rex_version() {
	case "$PKG" in
	# dpkg also remembers packages that were removed but left config files behind. Only a
	# Status of "install ok installed" means rex is actually installed.
	dpkg) dpkg-query -W -f '${Status} ${Version}\n' rex 2>/dev/null |
		sed -n 's/^install ok installed //p' ;;
	# When rex is missing, rpm -q prints "package rex is not installed" to standard output
	# instead of printing nothing. So ask whether rex is installed before asking its version.
	rpm) ! rpm -q rex >/dev/null 2>&1 || rpm -q --qf '%{VERSION}-%{RELEASE}\n' rex ;;
	apk) apk info -e -v rex 2>/dev/null | sed 's/^rex-//' ;;
	# pacman -Q prints the name and the version, such as "rex 1.2.0alpha214-1". A
	# pacman version cannot contain a hyphen, so the package spells Rex's version without
	# one. Every package format spells a snapshot or a preview its own way. That is fine,
	# because the closing message compares this version only with another one from the same
	# database, through version_order.
	pacman) pacman -Q rex 2>/dev/null | cut -d' ' -f2 ;;
	# FreeBSD's pkg writes a snapshot's version as 1.2.0.alpha214, with no hyphen, because
	# pkg reads a hyphen as the end of the package name.
	# pkg query fails when rex is not installed, and under set -e that would end the script.
	pkg) pkg query %v rex 2>/dev/null || true ;;
	esac
}

# version_order prints how two versions of rex sort, by the rules of the package database in
# PKG. It prints < when the first version is older, = when the two are the same, and > when
# the first is newer. When it cannot tell, it prints nothing, and the closing message then
# says only that the version changed.
#
#   PKG=dpkg; version_order 0.1.0~preview.22 0.1.0~alpha.2460   # prints >
#   PKG=rpm;  version_order 0.1.0~alpha.2460-1 0.1.0-1           # prints <
#
# Each package format has its own rules for sorting versions, and those rules are what put a
# snapshot before a preview of the same release. So the script does not compare versions
# itself. It asks the package manager, which comes with a way to do it:
#
#   dpkg    dpkg --compare-versions
#   rpm     rpm.vercmp, in the Lua that rpm 4.14 and later can run
#   pacman  vercmp
#   apk     apk version -t
#   pkg     pkg version -t
#
# rpm has no command for this, which is why it goes through Lua. Both versions come from the
# rpm database, and an rpm version cannot contain a quote, so they are safe to place inside
# the Lua string.
version_order() {
	case "$PKG" in
	dpkg)
		if dpkg --compare-versions "$1" lt "$2" 2>/dev/null; then echo '<'
		elif dpkg --compare-versions "$1" gt "$2" 2>/dev/null; then echo '>'
		elif dpkg --compare-versions "$1" eq "$2" 2>/dev/null; then echo '='
		fi
		;;
	rpm) sign_of "$(rpm --eval "%{lua: print(rpm.vercmp('$1', '$2'))}" 2>/dev/null)" ;;
	pacman) sign_of "$(vercmp "$1" "$2" 2>/dev/null)" ;;
	apk) apk version -t "$1" "$2" 2>/dev/null || true ;;
	pkg) pkg version -t "$1" "$2" 2>/dev/null || true ;;
	esac
}

# sign_of prints <, =, or > for a negative number, zero, or a positive number. rpm.vercmp and
# vercmp answer with such a number, and only its sign matters. Anything else, such as an
# error message, prints nothing.
#
#   sign_of -1   # prints <
#   sign_of 0    # prints =
#   sign_of 1    # prints >
sign_of() {
	case "$1" in
	-[0-9]*) echo '<' ;;
	0) echo '=' ;;
	[0-9]*) echo '>' ;;
	esac
}

# note_old_channel sets OLD_CHANNEL to the channel named in a repository file that an earlier
# run wrote. Its arguments are the file and a sed script that prints the channel from the
# file's contents. Call it before pick_channel, so that a run without --channel can keep the
# channel. That is also before the file is rewritten. For example, when
# /etc/yum.repos.d/rex.repo has this line:
#
#   baseurl=https://pkgs.superlogical.com/rex/rpm/preview/$basearch
#
# this call sets OLD_CHANNEL to preview:
#
#   note_old_channel /etc/yum.repos.d/rex.repo 's|^baseurl=.*/rpm/\([^/]*\)/.*|\1|p'
#
# When the file is missing or unreadable, OLD_CHANNEL stays empty. That means a first install,
# or a Rex that this script did not set up, and neither one counts as a switch.
note_old_channel() {
	OLD_CHANNEL=""
	if [ -r "$1" ]; then
		OLD_CHANNEL=$(sed -n "$2" "$1" | head -n 1)
	fi
}

# switching_channel succeeds when this run moves an installed Rex to another channel. The
# install functions use it to choose their install command:
#
#   if switching_channel; then
#       run $SUDO dnf distro-sync -y --refresh rex
#   else
#       run $SUDO dnf upgrade -y --refresh rex
#   fi
#
# A switch needs a command of its own because of how versions sort. The builds of one release
# sort in the same order in every package format: snapshots first, then previews, then the
# release itself. So the newest version on the new channel can be lower than the installed
# one:
#
#   0.1.0~preview.22   installed, from the preview channel
#   0.1.0~alpha.2460   the newest snapshot, which sorts lower
#
# The same happens on a move from 0.1.0 to a snapshot of 0.1.0, until the version of the next
# release is set. An upgrade never installs a lower version, so most package managers need a
# different command to make the move.
#
# Only a switch gets that command. On dnf, zypper, apk, and pkg, a run on the same channel
# upgrades as usual, so it never replaces a newer Rex from the same channel with an older one.
# apt and pacman install the channel's version either way, as they always have.
#
# The installed version counts too, not only the repository file. Older copies of this script
# handled a switch on dnf, zypper, apk, and pkg by rewriting the repository file and running
# the usual upgrade. When the new channel's version sorted lower, the upgrade did nothing, and
# the script printed "Nothing changed". Such a machine is left like this:
#
#   /etc/yum.repos.d/rex.repo   baseurl=.../rpm/snapshot/...   the new channel
#   installed rex               0.1.0~preview.22-1             still from the old channel
#
# Going by the file alone, a run with --channel snapshot is not a switch, so it would leave
# rex alone too. The version shows that rex came from preview (see version_channel). Because
# that is not the channel this run asked for, switching_channel succeeds, and the install
# functions move rex with the same commands they use for any other switch.
#
# The same rule moves a build from another channel that someone installed by hand, such as a
# snapshot on a machine set up for stable. The script cannot tell that case apart from a
# machine left behind, and in both cases the run asked for its own channel. Without a
# repository file from an earlier run, nothing counts as a switch, as note_old_channel says.
switching_channel() {
	[ -n "$OLD_VERSION" ] && [ -n "$OLD_CHANNEL" ] || return 1
	[ "$OLD_CHANNEL" = "$CHANNEL" ] || return 0
	installed_channel=$(version_channel "$OLD_VERSION")
	[ -n "$installed_channel" ] && [ "$installed_channel" != "$CHANNEL" ]
}

# version_channel prints the channel that a version of the rex package was built for:
# snapshot, preview, or stable. It prints nothing for a version it does not recognize. Then
# switching_channel goes by the repository file alone.
#
#   version_channel 0.1.0~alpha.2460-1   # prints snapshot
#   version_channel 0.1.0_pre22-r0       # prints preview
#   version_channel 0.1.0-r0             # prints stable
#
# Each package format spells a snapshot and a preview its own way:
#
#                 snapshot            preview             stable
#   dpkg, rpm     0.1.0~alpha.2460    0.1.0~preview.22    0.1.0
#   apk           0.1.0_alpha2460     0.1.0_pre22         0.1.0
#   pacman        0.1.0alpha2460      0.1.0preview22      0.1.0
#   pkg           0.1.0.alpha2460     0.1.0.pre22         0.1.0
#
# rpm, apk, and pacman also add a package release number after a hyphen, such as the -1 in
# 0.1.0-1 or the -r0 in 0.1.0-r0. version_channel ignores it, so a stable version is one made
# of numbers and dots alone.
#
# Older snapshots were spelled two other ways, and both still count as snapshots:
#
#   0.1.0~snapshot.2449, 0.1.0snapshot2449   the word snapshot instead of alpha
#   0.0.20260301120000                       a version made from the build time
#
# Rex releases start at 0.1, so no release begins with 0.0.
version_channel() {
	case "$1" in
	0.0.* | *alpha* | *snapshot*) echo snapshot ;;
	*preview* | *pre[0-9]*) echo preview ;;
	*)
		case "${1%%-*}" in
		"" | *[!0-9.]*) ;;
		*) echo stable ;;
		esac
		;;
	esac
}

# fetch downloads a URL to standard output, and fails on any HTTP error. It uses the first of
# these tools that is installed:
#
#   curl      most Linux systems
#   wget      Linux systems without curl
#   fetch(1)  FreeBSD, whose base system has neither curl nor wget
#
# On Linux, one of the first two is nearly always there. If neither is, install_apt installs
# curl before its first download, and the curl branch below is the one that runs. Everywhere
# else, the script stops before its first download and says that it needs curl or wget (see
# check_tools and pick_channel).
#
# Do not confuse FreeBSD's fetch(1) command with the fetch function below. Inside this script,
# fetch always means the function, so the command is run by its full path, /usr/bin/fetch.
#
#   fetch "$REPO/keys/rex.asc" > rex.asc
if [ -x /usr/bin/fetch ] && ! command -v curl >/dev/null 2>&1 &&
	! command -v wget >/dev/null 2>&1; then
	fetch() { /usr/bin/fetch -q -o - "$1"; }
elif command -v wget >/dev/null 2>&1 && ! command -v curl >/dev/null 2>&1; then
	fetch() { wget -q -O - "$1"; }
else
	fetch() { curl --proto '=https' --tlsv1.2 -fsSL "$1"; }
fi

# have_downloader succeeds when the system has one of the tools that fetch can use. Without
# one, fetch fails on every URL.
#
#   have_downloader || die "downloading Rex needs curl or wget"
have_downloader() {
	command -v curl >/dev/null 2>&1 || command -v wget >/dev/null 2>&1 || [ -x /usr/bin/fetch ]
}

# probe succeeds when a URL returns a body that contains the given text. It checks the body
# because a missing file can still come back as a successful web page, such as a login page.
# A third argument of gzip decompresses the body first, for files such as APKINDEX.tar.gz and
# rex.db that have no text to find until then. A login page is not gzip, so it still fails.
#
# A third argument of packagesite reads FreeBSD's catalogue, a compressed tar archive, and
# looks in the packagesite.yaml inside it. FreeBSD's tar recognizes the compression by itself.
#
#   probe "$REPO/apt/dists/stable/InRelease" "BEGIN PGP SIGNED MESSAGE"
#   probe "$REPO/apk/stable/x86_64/APKINDEX.tar.gz" APKINDEX gzip
#   probe "$REPO/arch/stable/x86_64/rex.db" %FILENAME% gzip
#   probe "$REPO/freebsd/stable/amd64/packagesite.pkg" '"name":"rex"' packagesite
probe() {
	case "${3:-}" in
	gzip) fetch "$1" 2>/dev/null | gzip -dc 2>/dev/null | grep -q -- "$2" ;;
	packagesite)
		fetch "$1" 2>/dev/null | tar -xOf - packagesite.yaml 2>/dev/null | grep -q -- "$2"
		;;
	*) fetch "$1" 2>/dev/null | grep -q -- "$2" ;;
	esac
}

# OS is the operating system, as uname -s prints it: Linux or FreeBSD.
OS=$(uname -s)
case "$OS" in
Linux | FreeBSD) ;;
*) die "this script installs Rex on Linux and FreeBSD only. See $REPO/ for other systems." ;;
esac
# ARCH is the architecture as Rex's archives and Debian name it. RPM_ARCH is the name rpm,
# apk, and pacman use, which is also what uname -m prints on Linux. FreeBSD's uname -m prints
# amd64 or arm64, the same names as ARCH. MUSL_LOADER is where musl's dynamic loader lives on
# this architecture. It exists only on musl systems (see install_tarball). On Debian and
# Ubuntu, install_apt asks apt for its architecture instead, because the kernel and the
# installed packages can disagree (see deb_arch there).
case "$(uname -m)" in
x86_64 | amd64) ARCH=amd64 RPM_ARCH=x86_64 MUSL_LOADER=/lib/ld-musl-x86_64.so.1 ;;
aarch64 | arm64) ARCH=arm64 RPM_ARCH=aarch64 MUSL_LOADER=/lib/ld-musl-aarch64.so.1 ;;
*) die "Rex is not available for $(uname -m). It supports x86_64 and aarch64 (arm64)." ;;
esac

# ID and ID_LIKE name the Linux distribution, and they choose the package manager at the end
# of the script. FreeBSD has an /etc/os-release too, but every FreeBSD installs with pkg, so
# the script does not read it there.
if [ "$OS" = FreeBSD ]; then
	ID=freebsd
else
	[ -r /etc/os-release ] ||
		die "cannot tell which Linux distribution this is, because /etc/os-release is missing"
	# shellcheck disable=SC1091
	. /etc/os-release
	ID="${ID:-unknown}"
fi
IDS=" $ID ${ID_LIKE:-} "

# pick_channel chooses the channel for this run, sets CHANNEL, and checks that the channel has
# been published. The first argument is a URL with @CHANNEL@ where the channel name goes, and
# the second is text the response must contain. An optional third argument is passed on to
# probe, so a compressed index can be checked too.
#
#   pick_channel "$REPO/apt/dists/@CHANNEL@/InRelease" "BEGIN PGP SIGNED MESSAGE"
#   pick_channel "$REPO/apk/@CHANNEL@/x86_64/APKINDEX.tar.gz" APKINDEX gzip
#
# The channel is the first of these:
#
#   1. the one named with --channel
#   2. OLD_CHANNEL, the one an earlier run set up, which note_old_channel read
#   3. DEFAULT_CHANNEL
#
# Keeping OLD_CHANNEL means that running the one-line install again only ever upgrades Rex on
# the channel it already follows. Moving to DEFAULT_CHANNEL instead could install an older
# build, because switching_channel installs whatever the new channel has. For example, once
# the default is stable:
#
#   1.3.0~preview.2   installed, from the preview channel
#   1.2.0             the newest stable release, which sorts lower
#
# So a channel change happens only when --channel asks for one.
#
# The channel must exist, or the script stops. It never tries another channel in its place.
# probe cannot tell a channel that was never published from one it could not reach for a
# moment. A fallback would therefore move a machine to another channel after a brief network
# error, and the repository file would keep it there for every system update that followed.
#
# Every install path downloads something here first, so this is also where the script stops
# when it has no curl or wget. Without that check, every probe would fail, and the script would
# report that it could not find the channel. That would send people looking for a problem with
# the release instead of a missing tool.
#
# A dry run skips the check and prints the rest of the plan, as it does when the repository is
# unreachable. This matters on a minimal Debian. There install_apt only prints the command that
# would install curl, so a dry run gets here with no download tool.
pick_channel() {
	[ "$DRY_RUN" = 1 ] || have_downloader ||
		die "downloading Rex needs curl or wget, and this system has neither. Install one, then" \
			"run this script again. Nothing was installed or changed."
	# hint ends the error below. It names --channel only when the script chose the channel,
	# because someone who passed --channel already knows about it.
	hint=""
	if [ -z "$CHANNEL" ]; then
		hint=" To install from another channel, pass --channel."
		# A hand-edited repository file, or a rex binary built from source, can name something
		# that is not a channel. Only a known channel is kept.
		case "$OLD_CHANNEL" in
		snapshot | preview | stable)
			CHANNEL="$OLD_CHANNEL"
			say "notice: keeping the $CHANNEL channel that Rex was installed from. Pass" \
				"--channel to switch."
			;;
		*) CHANNEL="$DEFAULT_CHANNEL" ;;
		esac
	fi
	url=$(printf '%s' "$1" | sed "s|@CHANNEL@|$CHANNEL|")
	probe "$url" "$2" "${3:-}" && return
	# Let a dry run finish even when the repository is unreachable, so it still shows a plan.
	[ "$DRY_RUN" = 1 ] && { say "warning: could not confirm the $CHANNEL channel exists"; return; }
	die "could not find the Rex $CHANNEL channel at $url. Either it has not been published" \
		"yet, or the repository could not be reached. Check your connection and run this" \
		"script again.$hint"
}

# fetch_key downloads the signing key named by its first argument, from $REPO/keys/, and
# saves it to the path given as its second argument. The file is owned by root and has mode
# 0644, so every user can read it.
#
#   fetch_key rex-archive-keyring.gpg /etc/apt/keyrings/rex-archive-keyring.gpg
#
# The key is saved only after it has downloaded in full, so a failed download never leaves
# an empty or partial key behind. A dry run downloads nothing.
fetch_key() {
	key_url="$REPO/keys/$1"
	say "+ fetch $key_url > $2 (mode 0644)"
	[ "$DRY_RUN" = 0 ] || return 0
	key_tmp=$(mktemp)
	if ! fetch "$key_url" >"$key_tmp"; then
		rm -f "$key_tmp"
		die "could not download $key_url"
	fi
	$SUDO install -m 0644 "$key_tmp" "$2"
	rm -f "$key_tmp"
}

# check_apt_candidate stops the script unless apt is about to install rex from the Rex
# repository. Its argument is the architecture that rex.sources names, which the error
# messages quote. Run it after apt-get update and before apt-get install:
#
#   run $SUDO apt-get update
#   check_apt_candidate arm64
#   run $SUDO apt-get install -y rex
#
# The pin that install_apt writes normally makes apt choose Rex. Another rule on the system
# can still outrank it, such as a pin of 1002 on the distribution's own release. apt would
# then install (R)?ex, or replace a working Rex with it on a later run. Stopping first leaves
# the system as it was.
#
# apt calls the version it would install the candidate. Two commands show where it comes
# from. apt-cache policy prints the candidate:
#
#   rex:
#     Installed: (none)
#     Candidate: 1.2.0~alpha.214
#
# apt-cache madison prints every version apt knows, each with the repository it comes from:
#
#   rex | 1.2.0~alpha.214 | https://pkgs.superlogical.com/rex/apt snapshot/main amd64 Packages
#   rex |   1.16.0-1 | http://deb.debian.org/debian trixie/main amd64 Packages
#
# The check passes when madison lists the candidate under $REPO/apt. madison pads its columns
# with spaces, so tr squeezes them to one before the match. policy runs with LC_ALL=C because
# apt translates the word "Candidate" in other languages.
#
# When the check fails, madison tells the error which of two problems it has:
#
#   - madison lists Rex versions from $REPO/apt, but the candidate is another one. Something
#     outranked the pin, and the error explains the priorities.
#   - madison lists no rex from $REPO/apt at all, because apt never read the Rex package
#     list. The only version left is the distribution's (R)?ex:
#
#       rex | 1.14.3-1 | http://ports.ubuntu.com/ubuntu-ports noble/universe arm64 Packages
#
#     Blaming a pin here would send you to the wrong file. On an architecture Rex does not
#     build for, such as armhf, the error says that Rex has no package for it. On amd64 or
#     arm64, the Architectures line in rex.sources must be empty or wrong, and the error
#     points at that line.
#
# The candidate alone cannot tell these apart, because it is (R)?ex in both.
#
# A dry run never wrote the repository files or ran apt-get update, so apt may not know the
# Rex repository yet. There the check only warns, and the dry run goes on to print the rest.
check_apt_candidate() {
	say "+ check that apt's candidate for rex comes from $REPO/apt"
	candidate=$(LC_ALL=C apt-cache policy rex 2>/dev/null | awk '/^ *Candidate:/ { print $2 }')
	versions=$(apt-cache madison rex 2>/dev/null | tr -s ' ')
	printf '%s\n' "$versions" | grep -qF -- "rex | $candidate | $REPO/apt " && return 0
	if [ "$DRY_RUN" = 1 ]; then
		say "warning: apt would not install rex from the Rex repository yet. A real run updates"
		say "the package lists first, then checks again."
		return 0
	fi
	if ! printf '%s\n' "$versions" | grep -qF -- "| $REPO/apt "; then
		# A failed download already stopped the script at apt-get update. Reaching this
		# point with a supported architecture means apt was never asked for the Rex list.
		case "$1" in
		amd64 | arm64 | "")
			die "apt found no rex package in $REPO/apt. Check that" \
				"/etc/apt/sources.list.d/rex.sources says 'Architectures: ${1:-amd64 or arm64}'," \
				"then run 'apt-get update' and 'apt-cache policy rex' to see what apt knows." \
				"Nothing was installed or removed."
			;;
		*)
			die "Rex has no package for $1, the architecture apt installs for on this" \
				"system. Rex is built for amd64 and arm64 only. Nothing was installed or removed."
			;;
		esac
	fi
	die "apt would install rex $candidate, which is not Rex. Debian and Ubuntu have an" \
		"unrelated package also named rex, the Perl automation framework (R)?ex, and apt" \
		"prefers it on this system. This script gave the Rex repository priority 1001 in" \
		"/etc/apt/preferences.d/rex, but a rule in /etc/apt/preferences or" \
		"/etc/apt/preferences.d outranks it. Run 'apt-cache policy rex' to see the" \
		"priorities. Nothing was installed or removed."
}

# install_apt sets up the Rex apt repository on Debian and Ubuntu, then installs rex.
install_apt() {
	# Minimal images such as debian:12 have no download tool and no HTTPS certificates.
	# Install both first, because checking the channel needs them.
	if ! command -v curl >/dev/null 2>&1 && ! command -v wget >/dev/null 2>&1; then
		run $SUDO apt-get update
		run $SUDO apt-get install -y ca-certificates curl
	fi
	# The pin written below already lets apt install a lower version, so a switch needs no
	# other command here. The old channel is read so that pick_channel can keep it, and so that
	# the closing message can say that Rex moved.
	note_old_channel /etc/apt/sources.list.d/rex.sources 's/^Suites: *//p'
	pick_channel "$REPO/apt/dists/@CHANNEL@/InRelease" "BEGIN PGP SIGNED MESSAGE"
	# deb_arch is the architecture that apt installs packages for, such as amd64. It goes in
	# the Architectures line of rex.sources, and apt downloads only the package lists for the
	# architectures named there. apt reports it like this:
	#
	#   $ apt-config dump --no-empty --format '%v%n' APT::Architecture
	#   amd64
	#
	# `dpkg --print-architecture` prints the same name, but it is not safe to run here. On
	# some systems /bin/sh is BusyBox, a single program that also provides small versions of
	# common commands, dpkg among them. Depending on how BusyBox was built, its shell may run
	# that small dpkg even when /usr/bin/dpkg is installed:
	#
	#   $ sh -c 'dpkg --print-architecture'
	#   dpkg: unrecognized option '--print-architecture'
	#
	# The Architectures line would then be empty, and apt would see no Rex package at all.
	# BusyBox has no apt-config, so the shell always runs apt's own.
	#
	# $ARCH is only a fallback, for an apt too old to answer. It comes from uname -m, which
	# names the kernel's architecture, and that can differ from the packages'. For example, a
	# 32-bit Raspberry Pi OS can run on a 64-bit kernel. There uname -m prints aarch64, but
	# apt installs armhf packages, and check_apt_candidate should say Rex has none for armhf.
	deb_arch=$(apt-config dump --no-empty --format '%v%n' APT::Architecture 2>/dev/null) ||
		deb_arch=""
	[ -n "$deb_arch" ] || deb_arch=$ARCH
	keyring=/etc/apt/keyrings/rex-archive-keyring.gpg
	make_dirs /etc/apt/keyrings
	fetch_key rex-archive-keyring.gpg "$keyring"
	# Signed-By tells apt to trust the Rex key for this repository only. The older apt-key
	# command would trust it for every repository on the system.
	put_file /etc/apt/sources.list.d/rex.sources 0644 <<EOF
Types: deb
URIs: $REPO/apt
Suites: $CHANNEL
Components: main
Architectures: $deb_arch
Signed-By: $keyring
EOF
	# Debian and Ubuntu have an unrelated package also named rex. It is (R)?ex, a Perl
	# automation framework, at version 1.14 or 1.16. Those numbers sort above every Rex version
	# until Rex itself passes them, because Rex versions start at 0.1. Left alone, apt would
	# install (R)?ex.
	#
	# Two pin records fix this. apt gives every available version of a package a priority, and
	# installs the version with the highest priority. Only when priorities tie does the higher
	# version number win. The first record in this file gives rex from the Rex repository a
	# priority of 1001. Both records apply to the rex package only.
	#
	# That priority has to be above 1000, for two reasons:
	#
	#   - apt never downgrades a package to a priority of 1000 or less. With a lower pin, an
	#     installed (R)?ex would stay, and moving to a channel whose newest Rex is older, which
	#     the top of this script promises, would do nothing.
	#   - Common settings give the distribution's own packages a high priority. A release
	#     named in APT::Default-Release gets 990, and people who mix stable and testing often
	#     pin a release at 900. Either would beat any pin of 900 or less.
	#
	# The second record tells apt to never install any other rex, which means (R)?ex. A
	# negative priority means "never install this version". When more than one record names
	# a package, apt gives each version the priority of the first record that matches it, so
	# the order matters. Rex versions match the first record. `release *` matches every
	# version, so the second record catches whatever the first did not.
	#
	# The first record is not enough alone, because of unattended-upgrades. That program
	# installs security updates by itself, once a day. Ubuntu turns it on by default, and it
	# is common on Debian. It installs only from the distribution's own repositories. To make
	# sure of that, it tells apt to never install from any other repository while it runs,
	# and that beats the first record. On Ubuntu 24.04, with only the first record and a Rex
	# that was a few days old, these were the priorities during its run:
	#
	#   0.2.0~alpha.230      never   the newest Rex, in the Rex repository
	#   1.14.3-1             500     (R)?ex, in Ubuntu's repository
	#   0.2.0~alpha.214      100     the installed Rex
	#
	# (R)?ex had the highest priority and a higher version number than the installed Rex, so
	# unattended-upgrades installed it as an upgrade. The rex command became a Perl script,
	# and the Rex services were gone. With the second record, (R)?ex has -1 in that table
	# and Rex stays installed.
	#
	# A fresh install does not show the problem. The installed Rex keeps its priority of 1001
	# for as long as the Rex repository still lists that build, and unattended-upgrades leaves
	# it alone. The repository lists only the newest builds of a channel. On the snapshot
	# channel, a build drops off the list after a day or two. The installed Rex then falls to
	# 100, as in the table.
	#
	# The second record also helps when apt cannot see the Rex repository at all, because
	# its file in /etc/apt/sources.list.d was removed or turned off. An Ubuntu release
	# upgrade turns off every repository that is not Ubuntu's own, for example. With only the
	# first record, the next full upgrade would then install (R)?ex.
	#
	# The same file is written out in two more places. One is the hand-setup step in
	# packaging/repo/rex.sources. The other is repair_apt_pin in
	# packaging/nfpm/scripts/postinstall.sh, which adds the second record to a file that an
	# older copy of this script wrote. Tests in .github/scripts/packaging-repo.test.js fail
	# when the three disagree.
	#
	# The pin names the host alone, because that is what apt calls a repository's origin.
	# REX_PACKAGE_HOST can include a port, for testing against a local copy of the
	# repository. A pin with the port matches nothing, so the second record would give every
	# rex a priority of -1, and apt would have nothing to install. apt also writes an IPv6
	# address without its brackets:
	#
	#   REX_PACKAGE_HOST         Pin: origin
	#   pkgs.superlogical.com    pkgs.superlogical.com
	#   10.0.2.2:8443            10.0.2.2
	#   [fd00::2]:8443           fd00::2
	case "$PACKAGE_HOST" in
	\[*)
		apt_origin=${PACKAGE_HOST#\[}
		apt_origin=${apt_origin%%\]*}
		;;
	*) apt_origin=${PACKAGE_HOST%%:*} ;;
	esac
	put_file /etc/apt/preferences.d/rex 0644 <<EOF
Package: rex
Pin: origin $apt_origin
Pin-Priority: 1001

Package: rex
Pin: release *
Pin-Priority: -1
EOF
	run $SUDO apt-get update
	PKG=dpkg
	OLD_VERSION=$(rex_version)
	# An installed rex that Superlogical did not build is (R)?ex. Every Rex package names
	# Superlogical as its maintainer (see packaging/nfpm/nfpm.yaml), so dpkg can tell them apart:
	#
	#   $ dpkg-query -W -f '${Maintainer}' rex
	#   Debian Perl Group <pkg-perl-maintainers@lists.alioth.debian.org>
	#
	# The script says it is replacing (R)?ex, and forgets its version. The closing message
	# then treats this run as a first install and explains how to start the services, instead
	# of reporting "Upgraded Rex from 1.16.0-1".
	if [ -n "$OLD_VERSION" ]; then
		case "$(dpkg-query -W -f '${Maintainer}' rex 2>/dev/null)" in
		*[Ss]uperlogical*) ;;
		*)
			say "notice: replacing rex $OLD_VERSION, an unrelated package with the same name, with Rex"
			OLD_VERSION=""
			;;
		esac
	fi
	check_apt_candidate "$deb_arch"
	# apt-get install also upgrades rex when it is already installed. If the new package
	# changes a config file that you edited, such as /etc/rex/accounts.jsonc, dpkg normally
	# stops to ask which copy to keep. A script piped to sh has no terminal to ask on, so the
	# upgrade would fail halfway through. These two options answer for it:
	#
	#   --force-confdef  take the new file when you never edited the old one
	#   --force-confold  otherwise keep your file, and save the new one as .dpkg-dist
	#
	# Keeping your file is the answer dpkg suggests when it asks.
	#
	# --allow-downgrades lets apt act on the pin when that means a lower version number: when
	# it replaces (R)?ex, and when it moves to a channel whose newest Rex is older. Without
	# it, -y refuses the change and stops with this error:
	#
	#   E: Packages were downgraded and -y was used without --allow-downgrades.
	#
	# It changes nothing when Rex is already current. apt still prints "rex is already the
	# newest version" and succeeds.
	#
	# The rex package recommends systemd, because its services are systemd units, and apt
	# installs recommended packages unless told not to. Where systemd is not running, as in
	# most containers, those packages do nothing. On ubuntu:24.04 they are 46 packages in all,
	# dbus and python3 among them. So there the script adds --no-install-recommends:
	#
	#   apt-get install -y --allow-downgrades --no-install-recommends ... rex
	#
	# Nothing is lost if the container runs systemd later. The unit files come with the rex
	# package, not with systemd, and a container has to install systemd before it can run it.
	# The same goes for a Containerfile build of an image that will boot systemd. The build does
	# not run systemd, and the image installs systemd itself.
	#
	# dnf and zypper get no such option, because they did not install systemd for the
	# recommendation when tested on fedora:43 and opensuse/tumbleweed.
	#
	# The variable holds one option or nothing, so it splits safely.
	no_recommends=""
	systemd_running || no_recommends=--no-install-recommends
	# shellcheck disable=SC2086
	run $SUDO env DEBIAN_FRONTEND=noninteractive apt-get install -y --allow-downgrades \
		$no_recommends -o Dpkg::Options::=--force-confdef -o Dpkg::Options::=--force-confold rex
}

# install_yum sets up the Rex rpm repository on the RHEL and Fedora families, then installs
# rex.
install_yum() {
	note_old_channel /etc/yum.repos.d/rex.repo 's|^baseurl=.*/rpm/\([^/]*\)/.*|\1|p'
	pick_channel "$REPO/rpm/@CHANNEL@/$RPM_ARCH/repodata/repomd.xml" "<repomd"
	# gpgcheck verifies the signature on each package. repo_gpgcheck also verifies the
	# signature on the repository's package list, so the list cannot be altered either.
	#
	# gpgkey names the key's URL in the repository, so if the key ever changes, dnf picks up
	# the new one from there.
	put_file /etc/yum.repos.d/rex.repo 0644 <<EOF
[rex]
name=Rex ($CHANNEL)
baseurl=$REPO/rpm/$CHANNEL/\$basearch
enabled=1
gpgcheck=1
repo_gpgcheck=1
gpgkey=$REPO/keys/rex.asc
EOF
	# Every supported release has dnf, but some trimmed-down images only have yum. Both
	# read the same repository file and take the same options here.
	manager=yum
	! command -v dnf >/dev/null 2>&1 || manager=dnf
	# dnf 5, in Fedora 41 and later, does nothing when asked to install a package that is
	# already installed, even when the repository has a newer one. So an installed rex is
	# upgraded instead. dnf may be using a copy of the repository's package list from before
	# the latest release, and --refresh downloads the list again first.
	PKG=rpm
	OLD_VERSION=$(rex_version)
	# Fedora packages (R)?ex, an unrelated Perl automation framework, under the name Rex, with
	# a capital R. rpm package names are case-sensitive, so the two never mix up in
	# rex_version, and dnf installs our rex when asked for rex. But both packages install
	# /usr/bin/rex, and rpm refuses to let two packages own one file. With Rex installed, the
	# install below would fail with a file conflict that does not say why. Stop first with a
	# message that does.
	if rpm -q Rex >/dev/null 2>&1; then
		die "this system has the package Rex (capital R) installed. That is (R)?ex, an" \
			"unrelated Perl automation framework, and it also installs /usr/bin/rex. Remove it" \
			"with 'sudo $manager remove Rex', then run this script again."
	fi
	# After a switch to a channel whose version sorts lower, dnf upgrade leaves the installed
	# rex alone, and dnf downgrade does not move it either. distro-sync installs the version
	# that the repositories offer, whether it is higher or lower. Because rex is named, no
	# other package changes.
	if switching_channel; then
		run $SUDO "$manager" distro-sync -y --refresh rex
	elif [ -n "$OLD_VERSION" ]; then
		run $SUDO "$manager" upgrade -y --refresh rex
	else
		run $SUDO "$manager" install -y rex
	fi
}

# install_zypper sets up the Rex rpm repository on openSUSE, then installs rex.
install_zypper() {
	# zypper keeps the repository added below in /etc/zypp/repos.d/rex.repo, a file named after
	# the repository's alias. Read the old channel from it before it is removed.
	note_old_channel /etc/zypp/repos.d/rex.repo 's|^baseurl=.*/rpm/\([^/]*\)/.*|\1|p'
	pick_channel "$REPO/rpm/@CHANNEL@/$RPM_ARCH/repodata/repomd.xml" "<repomd"
	# Import the Rex key from a known URL. zypper's --gpg-auto-import-keys would instead
	# trust whatever key the repository itself names.
	run $SUDO rpm --import "$REPO/keys/rex.asc"
	# zypper refuses to add a repository under a name that is already in use. So when the
	# script runs again, it removes the repository it added last time and adds it back. The
	# new one then points at the channel given to this run.
	if zypper --non-interactive repos rex >/dev/null 2>&1; then
		run $SUDO zypper --non-interactive removerepo rex
	fi
	run $SUDO zypper --non-interactive addrepo --refresh --gpgcheck \
		"$REPO/rpm/$CHANNEL/$RPM_ARCH" rex
	PKG=rpm
	OLD_VERSION=$(rex_version)
	# After a switch to a channel whose version sorts lower, zypper install, zypper update,
	# and zypper install --oldpackage all keep the installed rex. zypper dist-upgrade replaces
	# packages with the versions the repositories offer, higher or lower, and --from rex limits
	# it to the Rex repository. That repository holds only rex, so no other package changes.
	if switching_channel; then
		run $SUDO zypper --non-interactive dist-upgrade --from rex
	else
		# Unlike dnf 5, zypper install also upgrades rex when it is already installed.
		run $SUDO zypper --non-interactive install rex
	fi
}

# install_apk sets up the Rex apk repository on Alpine, then installs rex. The repository is
# one line in /etc/apk/repositories.d/rex.list, such as:
#
#   https://pkgs.superlogical.com/rex/apk/stable
#
# apk adds its architecture and the index name to that URL, so `apk update` then downloads
# https://pkgs.superlogical.com/rex/apk/stable/x86_64/APKINDEX.tar.gz.
install_apk() {
	note_old_channel /etc/apk/repositories.d/rex.list 's|.*/apk/\([^/]*\)/*$|\1|p'
	# apk names architectures the way uname -m does, as rpm does, so RPM_ARCH is the
	# directory name.
	pick_channel "$REPO/apk/@CHANNEL@/$RPM_ARCH/APKINDEX.tar.gz" APKINDEX gzip
	make_dirs /etc/apk/keys
	fetch_key "$APK_KEY_NAME" "/etc/apk/keys/$APK_KEY_NAME"
	# apk reads every *.list file in /etc/apk/repositories.d, as well as
	# /etc/apk/repositories, so the Rex line gets a file of its own. The script writes the
	# whole file each time, so running it again, even with another channel, replaces the line
	# instead of adding a second one. /etc/apk/repositories is never changed.
	make_dirs /etc/apk/repositories.d
	printf '%s\n' "$REPO/apk/$CHANNEL" | put_file /etc/apk/repositories.d/rex.list 0644
	# apk keeps a copy of each repository's index, the list of packages the repository
	# offers. apk-tools 2.14.13, in Alpine 3.21 and 3.22, reuses a copy that is less than a
	# few hours old, even during apk update. A snapshot published since then stays hidden,
	# and the run says "Nothing changed". Alpine 3.20 and edge download the index as expected.
	#
	# --force-refresh downloads an index whatever its age. Adding it to the first command
	# would download every repository's index on every run, which came to 8 MB on a test
	# machine with eight repositories. So a second command refreshes the Rex repository
	# alone, which --repositories-file names. Its index is about 1 KB. apk-tools 2.14 and 3
	# both accept both options.
	run $SUDO apk update
	run $SUDO apk update --force-refresh --repositories-file /etc/apk/repositories.d/rex.list
	PKG=apk
	OLD_VERSION=$(rex_version)
	if ! switching_channel; then
		# Without -u (--upgrade), apk add sees that rex is installed and leaves it at the old
		# version.
		run $SUDO apk add -u rex
		return
	fi
	# After a switch to a channel whose version sorts lower, apk add -u keeps the installed
	# rex. apk upgrade -a would move it, but it does more than it is asked to. Even with rex
	# named, it applies every other pending upgrade, and it upgrades apk-tools first.
	#
	# Asking for the exact version makes apk install it, higher or lower, and changes nothing
	# else:
	#
	#   apk add rex=0.1.0_alpha2460-r0
	#   apk add rex
	#
	# The first command also writes rex=0.1.0_alpha2460-r0 into /etc/apk/world, the list of
	# packages that apk keeps installed. That entry would hold rex at this version for good.
	# The second command puts back a plain rex, so later upgrades work again. It installs
	# nothing.
	#
	# apk search prints the newest rex that the repositories offer, such as
	# rex-0.1.0_alpha2460-r0, and leaves out the installed one. rex.list no longer names the
	# old channel, so this is the new channel's newest rex. A dry run has not downloaded the
	# new channel's list, so it prints a placeholder instead.
	want_version="<newest version on the $CHANNEL channel>"
	if [ "$DRY_RUN" = 0 ]; then
		want_version=$(apk search -x rex 2>/dev/null | sed -n 's/^rex-//p' | head -n 1)
		[ -n "$want_version" ] || die "apk found no rex in $REPO/apk/$CHANNEL after apk update."
	fi
	run $SUDO apk add "rex=$want_version"
	run $SUDO apk add rex
}

# install_pacman sets up the Rex pacman repository on Arch Linux and the distributions built
# on it, then installs rex. The repository gets a file of its own, /etc/pacman.d/rex.conf:
#
#   [rex]
#   SigLevel = Required DatabaseRequired
#   Server = https://pkgs.superlogical.com/rex/arch/stable/$arch
#
# and /etc/pacman.conf gets one line that tells pacman to read it:
#
#   Include = /etc/pacman.d/rex.conf
#
# pacman replaces $arch with the machine's architecture, so on x86_64 it downloads the
# package list from https://pkgs.superlogical.com/rex/arch/stable/x86_64/rex.db.
install_pacman() {
	note_old_channel /etc/pacman.d/rex.conf 's|^Server *= *.*/arch/\([^/]*\)/.*|\1|p'
	# pacman names architectures the way uname -m does, as rpm does, so RPM_ARCH is the
	# directory name. rex.db is a gzip-compressed tar file that describes each package in the
	# repository, and every description has a %FILENAME% line.
	pick_channel "$REPO/arch/@CHANNEL@/$RPM_ARCH/rex.db" %FILENAME% gzip
	# pacman keeps its own keyring of OpenPGP keys, separate from any user's. Adding a key to
	# that keyring is not enough for pacman to trust it. The key must also be signed by the
	# keyring's local master key, which says "this machine trusts this key." Arch's own keys
	# get that signature when the archlinux-keyring package is installed. The Rex key gets it
	# from pacman-key --lsign-key:
	#
	#   pacman-key --init                  # create the keyring, if there is none yet
	#   pacman-key --add rex.asc           # add the Rex key to it
	#   pacman-key --lsign-key E28636AC... # sign the Rex key with the local master key
	#
	# All three are safe to run again. --lsign-key needs the key's full fingerprint, which
	# the script reads from the key file, so the key is downloaded even on a dry run. That
	# download changes nothing on the system. gpg is always there, because pacman needs it.
	key_url="$REPO/keys/rex.asc"
	key_file=$(mktemp)
	say "+ fetch $key_url > $key_file"
	fpr=""
	if fetch "$key_url" >"$key_file"; then
		# gpg --with-colons prints one field per colon, and the first "fpr" line holds the
		# fingerprint of the main key in field 10:
		#
		#   fpr:::::::::E28636AC71905C6DDE40C1EDFAA6B80F641307A7:
		#
		# --show-keys only reads the file, but gpg still wants a home directory. A throwaway
		# one keeps it from creating ~/.gnupg for whoever runs the script.
		gpg_home=$(mktemp -d)
		fpr=$(gpg --homedir "$gpg_home" --show-keys --with-colons "$key_file" 2>/dev/null |
			awk -F: '$1 == "fpr" { print $10; exit }')
		rm -rf "$gpg_home"
	fi
	if [ -z "$fpr" ]; then
		rm -f "$key_file"
		[ "$DRY_RUN" = 1 ] || die "could not read the Rex signing key from $key_url"
		say "warning: could not download $key_url, so the fingerprint below is a placeholder"
		fpr="<fingerprint of rex.asc>"
	fi
	run $SUDO pacman-key --init
	run $SUDO pacman-key --add "$key_file"
	run $SUDO pacman-key --lsign-key "$fpr"
	rm -f "$key_file"
	# The script writes the whole file each time, so running it again, even with another
	# channel, replaces the [rex] section instead of adding a second one. pacman does not read
	# a directory of repository files the way apt and dnf do, so the Include line in
	# /etc/pacman.conf is what makes pacman see this file. append_line adds it only once, and
	# nothing else in pacman.conf is changed.
	#
	# SigLevel says which signatures pacman checks. By default it checks the signature on
	# each package but not the one on rex.db, the list of packages. Required DatabaseRequired
	# checks both, so nobody can alter the list either, as repo_gpgcheck does for dnf.
	put_file /etc/pacman.d/rex.conf 0644 <<EOF
[rex]
SigLevel = Required DatabaseRequired
Server = $REPO/arch/$CHANNEL/\$arch
EOF
	append_line /etc/pacman.conf "Include = /etc/pacman.d/rex.conf"
	PKG=pacman
	OLD_VERSION=$(rex_version)
	# Omarchy refuses the pacman -Syu below, so it installs rex another way.
	if on_omarchy; then
		install_pacman_omarchy
		return
	fi
	# Arch expects every package on the system to be up to date at the same time. Each
	# package is built against the newest version of everything else, so installing one
	# without upgrading the rest can leave either of them broken. That is why the command is
	# -Syu and not just -S:
	#
	#   -S  install rex
	#   -y  download the newest package lists from every repository first
	#   -u  upgrade every other package that is out of date
	#
	# pacman -S also reinstalls a package that is already up to date. That would run the
	# package's upgrade script and restart the running Rex services for nothing. --needed
	# skips rex in that case, as apt-get install does. It skips rex only when the version is
	# the same, so after a switch it still installs a rex that sorts lower than the installed
	# one.
	#
	# Every channel's section is named [rex], so pacman saves the package list of whichever
	# channel it uses in the same file, /var/lib/pacman/sync/rex.db. With one -y, pacman skips
	# the download when that file is at least as new as the server's copy. After a switch, the
	# file on disk is often the newer one, because snapshots are published far more often than
	# previews or releases. pacman then keeps the old channel's list, downloads the new
	# channel's signature, finds that the two do not match, and stops:
	#
	#   error: rex: signature from "..." is invalid
	#
	# With a second -y, pacman always downloads every package list. Only a switch needs that,
	# so a run on the same channel keeps one -y and does not download every list again.
	refresh=-Syu
	! switching_channel || refresh=-Syyu
	say "On Arch, installing a package also upgrades the rest of the system."
	run $SUDO pacman "$refresh" --needed --noconfirm rex
}

# on_omarchy succeeds when the machine runs Omarchy, a desktop setup built on Arch Linux.
#
#   if on_omarchy; then install_pacman_omarchy; fi
#
# Omarchy wants every system upgrade to go through its own `omarchy update` command, which
# also takes a snapshot and runs Omarchy's migrations. It enforces that with a pacman hook,
# a small file that tells pacman to run a program before it changes any packages:
#
#   /usr/share/libalpm/hooks/00-omarchy-update-guard.hook
#     [Trigger]
#     Operation = Upgrade
#     ...
#     [Action]
#     Exec = /usr/bin/omarchy-update-pacman-guard
#     AbortOnFail
#
# The program, the guard, looks at the pacman command that started it. If the command has
# both -S and -u, the guard fails, and AbortOnFail makes pacman cancel the whole command.
# The hook only runs when the command would upgrade at least one package, so:
#
#   pacman -Syu rex   fails when any package is out of date, or when rex itself is upgraded
#   pacman -S rex     always gets through, because it has no -u
#
# Omarchy does not change /etc/os-release, which still says ID=arch. That file is all the
# script uses to pick a package manager, so Omarchy needs a check of its own.
#
# Any one of these signs means Omarchy:
#
#   1. A hook that runs the guard, in pacman's own hook directory or in a directory that
#      pacman.conf adds with HookDir. The check looks for the guard's name inside each hook,
#      not for the hook's file name, so it also finds a copy saved under another name.
#   2. The guard program, /usr/bin/omarchy-update-pacman-guard.
#   3. The omarchy package, which installs both, or omarchy-dev, its development build.
#
# The check accepts weak signs on purpose. If it calls a plain Arch machine Omarchy, the
# Omarchy install still works there. If it misses a real Omarchy machine, the install fails.
on_omarchy() {
	# pacman-conf prints one HookDir per line. pacman always reads /usr/share/libalpm/hooks as
	# well, but pacman-conf leaves it out, so it is added here.
	{ echo /usr/share/libalpm/hooks; pacman-conf HookDir 2>/dev/null; } |
		while IFS= read -r dir; do cat "$dir"/*.hook 2>/dev/null; done |
		grep -q omarchy-update-pacman-guard && return 0
	[ ! -e /usr/bin/omarchy-update-pacman-guard ] || return 0
	# pacman -Q prints each package that is installed and an error for each one that is not,
	# and it fails if any is missing. So its exit status cannot say whether one of the two is
	# installed, but any output can.
	pacman -Qq omarchy omarchy-dev 2>/dev/null | grep -q .
}

# install_pacman_omarchy installs rex on Omarchy without upgrading the rest of the system,
# using the Rex repository that install_pacman has just set up. It runs two commands:
#
#   pacman -Syy --config /tmp/tmp.XXXXXX  # download the Rex package list, and no other
#   pacman -S --needed --noconfirm rex    # install rex, or upgrade it
#
# Neither has -u, so Omarchy's guard lets both through. Two simpler commands do not work:
#
#   pacman -Syu rex   The guard cancels it. The -y part has already run by then, so every
#                     package list is newer than the installed packages.
#   pacman -Sy rex    The guard allows it, but it has the same problem. It downloads every
#                     package list and upgrades nothing. Omarchy installs packages with
#                     `omarchy pkg add`, which runs pacman -S without -y. The next package
#                     added that way would come from the newer lists, built for newer
#                     libraries than the machine has, and it could fail to run. Arch calls
#                     this a partial upgrade.
#
# The first command reads a temporary pacman.conf that lists only the Rex repository, so the
# other package lists stay as they are. The second reads the real /etc/pacman.conf.
#
# Installing rex without upgrading anything else is safe, even though Arch normally asks for
# both at once. Rex needs only glibc and pam, which every Arch system has, and it is built for
# glibc 2.26, which is much older than any glibc Arch ships.
#
# After this, `omarchy update` keeps Rex up to date like any other package, because the Rex
# repository is in /etc/pacman.conf.
install_pacman_omarchy() {
	# The temporary pacman.conf starts with the [options] section of the real one, so pacman
	# saves the Rex package list in the usual place and checks its signature with the usual
	# keyring. pacman-conf prints the real configuration in pacman.conf's own format, and the
	# awk command keeps the lines from [options] up to the first repository:
	#
	#   [options]                       <- kept
	#   DBPath = /var/lib/pacman/       <- kept
	#   GPGDir = /etc/pacman.d/gnupg/   <- kept
	#   ...
	#   [omarchy]                       <- dropped, with everything after it
	#
	# Then one line adds the Rex repository. Like the key file in install_pacman, this file
	# is written even on a dry run, because it lives in /tmp and does not change the system.
	only_rex=$(mktemp)
	pacman-conf | awk '/^\[/ { keep = ($0 == "[options]") } keep' >"$only_rex"
	if ! grep -qxF '[options]' "$only_rex"; then
		rm -f "$only_rex"
		die "pacman-conf could not read /etc/pacman.conf"
	fi
	echo "Include = /etc/pacman.d/rex.conf" >>"$only_rex"
	say "Omarchy upgrades the system with 'omarchy update', so only the Rex package list is"
	say "refreshed and nothing else is upgraded."
	# With one -y, pacman skips the download when the list on disk is at least as new as the
	# one on the server. That is wrong after a switch to another channel, where the old
	# channel's list can be newer than the new one's. A second -y always downloads it. The
	# list is a few kilobytes.
	run $SUDO pacman -Syy --config "$only_rex"
	rm -f "$only_rex"
	run $SUDO pacman -S --needed --noconfirm rex
	say "'omarchy update' upgrades Rex from now on. 'omarchy refresh pacman' and"
	say "'omarchy channel set' replace /etc/pacman.conf, which removes the Rex repository."
	say "Run this script again after either one to add it back."
}

# The directory of fingerprints that pkg checks the Rex repository's signing key against. A
# fingerprint is the SHA-256 of a public key file. pkg trusts a key when a file in trusted/
# lists its fingerprint, and refuses it when a file in revoked/ does.
PKG_FINGERPRINTS=/usr/local/etc/pkg/fingerprints/rex

# install_pkg sets up the Rex pkg repository on FreeBSD, then installs rex. It writes two files.
# The first trusts the Rex signing key:
#
#   /usr/local/etc/pkg/fingerprints/rex/trusted/rex
#     function: "sha256"
#     fingerprint: "0c717716999a3a7fd37b2359e834cac499f16a9259f31094d0d85e0f3074696e"
#
# The second describes the repository:
#
#   /usr/local/etc/pkg/repos/rex.conf
#     rex: {
#       url: "https://pkgs.superlogical.com/rex/freebsd/stable/${ARCH}",
#       signature_type: "fingerprints",
#       fingerprints: "/usr/local/etc/pkg/fingerprints/rex",
#       enabled: yes
#     }
#
# pkg replaces ${ARCH} with amd64 or aarch64. On an arm64 machine, `pkg update` then downloads
# https://pkgs.superlogical.com/rex/freebsd/stable/aarch64/meta.conf and the catalogue beside
# it.
install_pkg() {
	# pkg calls arm64 aarch64, as rpm does, but keeps the name amd64.
	pkg_arch=aarch64
	[ "$ARCH" != amd64 ] || pkg_arch=amd64
	# A channel's catalogue can exist and still list no rex, so the check looks inside it for
	# a rex entry. When there is none, pick_channel stops. The script does not install the
	# binary from the release archive instead, because that would leave out the rc.d services.
	# Every channel publishes a FreeBSD package, so a missing entry means something is wrong.
	note_old_channel /usr/local/etc/pkg/repos/rex.conf 's|^ *url: *".*/freebsd/\([^/]*\)/.*|\1|p'
	pick_channel "$REPO/freebsd/@CHANNEL@/$pkg_arch/packagesite.pkg" '"name":"rex"' packagesite

	# A new FreeBSD system has only /usr/sbin/pkg, a small program that offers to install the
	# real pkg the first time it runs. pkg -N succeeds only once the real pkg is installed, and
	# never asks. ASSUME_ALWAYS_YES answers the bootstrap's question for a script with no
	# terminal.
	if ! pkg -N >/dev/null 2>&1; then
		run $SUDO env ASSUME_ALWAYS_YES=yes pkg bootstrap
	fi

	# Trust the signing key. The catalogue is signed with the same RSA key as the Alpine
	# packages, so the script downloads that key and writes its SHA-256 as the fingerprint. As
	# on Arch, a dry run downloads the key too, which changes nothing on the system.
	key_url="$REPO/keys/$APK_KEY_NAME"
	key_file=$(mktemp)
	say "+ fetch $key_url > $key_file"
	fpr=""
	if fetch "$key_url" >"$key_file"; then
		fpr=$(sha256 -q "$key_file")
	fi
	rm -f "$key_file"
	if [ -z "$fpr" ]; then
		[ "$DRY_RUN" = 1 ] || die "could not download the Rex signing key from $key_url"
		say "warning: could not download $key_url, so the fingerprint below is a placeholder"
		fpr="<sha256 of $APK_KEY_NAME>"
	fi
	# Keep the quotes. pkg reads this file in UCL, its configuration format, where a bare value
	# that starts with a digit is a number. Most fingerprints still come through as text, but
	# not all. Without quotes, pkg reads
	#
	#   fingerprint: 6e1234363854ff888cff4b8e7875d600c2682390412a8cf79b37d0b11148b0fa
	#
	# as 6 times 10 to the power of 1234363854. That number is too large, so pkg refuses the
	# file and trusts no Rex key. Quotes make pkg read every fingerprint as text, as in
	# FreeBSD's own files under /usr/share/keys/pkg/trusted.
	make_dirs "$PKG_FINGERPRINTS/trusted" "$PKG_FINGERPRINTS/revoked"
	put_file "$PKG_FINGERPRINTS/trusted/rex" 0644 <<EOF
function: "sha256"
fingerprint: "$fpr"
EOF

	# Describe the repository.
	make_dirs /usr/local/etc/pkg/repos
	put_file /usr/local/etc/pkg/repos/rex.conf 0644 <<EOF
rex: {
  url: "$REPO/freebsd/$CHANNEL/\${ARCH}",
  signature_type: "fingerprints",
  fingerprints: "$PKG_FINGERPRINTS",
  enabled: yes
}
EOF

	# pkg update exits 0 even when it refuses the catalogue, for example because the signature
	# does not match the fingerprint. pkg install would then only say that it found no rex. So
	# check that pkg now knows rex from this repository, and say how to find out why if not.
	run $SUDO pkg update -r rex
	if [ "$DRY_RUN" = 0 ] && [ -z "$(pkg rquery -r rex %v rex 2>/dev/null)" ]; then
		die "pkg could not read the Rex repository at $REPO/freebsd/$CHANNEL/$pkg_arch. Run" \
			"'pkg update -f -r rex' to see why."
	fi
	PKG=pkg
	OLD_VERSION=$(rex_version)
	# -r rex installs from the Rex repository only. An installed rex is upgraded with pkg
	# upgrade, the command meant for it, as dnf does.
	#
	# After a switch to a channel whose version sorts lower, pkg upgrade leaves rex alone at
	# first. A later pkg upgrade, run for some other reason, then moves rex to the new channel
	# anyway. -f installs the repository's rex right away instead, whether it is higher or
	# lower.
	if switching_channel; then
		run $SUDO pkg install -f -y -r rex rex
	elif [ -n "$OLD_VERSION" ]; then
		run $SUDO pkg upgrade -y -r rex rex
	else
		run $SUDO pkg install -y -r rex rex
	fi
}

# release_entries reads release JSON on its standard input and writes it out with every "{"
# replaced by a line break. Each archive's entry then sits on a line of its own, so grep can
# pick out one archive by its file name:
#
#   fetch "$RELEASES/api/releases/rex/preview" | release_entries |
#       grep '"filename":"rex-linux-amd64.tar.gz"'
#
# For a release like this one:
#
#   {"channel":"preview",...,"artifacts":[{"filename":"rex-linux-amd64.tar.gz",...},{...}]}
#
# it prints these lines:
#
#   (an empty line, because the JSON starts with "{")
#   "channel":"preview",...,"artifacts":[
#   "filename":"rex-linux-amd64.tar.gz",...,"sha256":"0c71...",...},
#   ...
#
# This uses sed instead of `tr '{' '\n'`, because some minimal images, such as photon:5.0, have
# no tr. A pipeline does not stop when one of its commands is missing. It only prints nothing.
# The script would then read that as a release without the archive, and report the wrong
# problem. The script needs sed everywhere, and check_tools makes sure it is installed.
#
# In the sed command, the line break is a backslash followed by a real newline, which is the
# portable way to write it. GNU sed also accepts "\n" there, but FreeBSD's sed would insert the
# letter n.
release_entries() {
	sed 's/{/\
/g'
}

# install_tarball installs the rex binary into BIN_DIR, which is /usr/local/bin, or
# ~/.local/bin with --user. --tarball, --user, and --tarball-file run it, and so do the
# installs for Amazon Linux 2 and image-based systems.
#
# The binary comes from one of two places:
#
#   - the channel's latest release archive. Its SHA-256 checksum must match the one the
#     release lists, or nothing is installed (download_tarball).
#   - the archive given to --tarball-file. Nothing is downloaded (unpack_tarball_file).
#
# With --user, it then finishes the setup with user_setup.
#
# It stops before it downloads anything when a package already owns the file it would write
# (see packaged_rex).
install_tarball() {
	owner=$(packaged_rex)
	if [ -n "$owner" ]; then
		die "$BIN_DIR/rex belongs to the installed $owner package, and installing the release" \
			"archive would overwrite it. pkg would then report the file as changed, and the" \
			"package's next upgrade would replace it again. To update Rex, run this script" \
			"without --tarball or --tarball-file. To use the release archive instead, remove" \
			"the package first with 'pkg delete rex'. To add a copy for your account alone," \
			"pass --user. Nothing was installed or changed."
	fi
	# Unpacking the archive needs tar and gzip. For --tarball, --user, and --tarball-file,
	# check_tools has already made sure that both are installed, and image-based systems turn
	# on one of those modes. install_amzn2, the other caller, installs both first.
	dir=$(mktemp -d)
	trap 'rm -rf "$dir"' EXIT
	if [ -n "$TARBALL_FILE" ]; then
		unpack_tarball_file
	else
		download_tarball
	fi
	replacing=0
	[ ! -e "$BIN_DIR/rex" ] || replacing=1
	if [ "$USER_MODE" = 1 ]; then
		# The directory belongs to the caller, so a plain mkdir with their own umask is right.
		# make_dirs is for directories that every account must be able to read.
		run mkdir -p "$BIN_DIR"
	elif [ ! -d "$BIN_DIR" ]; then
		# /usr/local/bin nearly always exists. On an image-based system it lives in
		# /var/usrlocal, which an OS image run as a container can have without bin.
		#
		# This does not call make_dirs, because its loop variable is also named dir and would
		# overwrite the temporary directory that holds the new rex.
		run $SUDO install -d -m 0755 "$BIN_DIR"
	fi
	run $SUDO install -m 0755 "$dir/rex" "$BIN_DIR/rex"
	if [ "$DRY_RUN" = 1 ]; then
		[ "$USER_MODE" = 0 ] || user_setup
		say "Dry run: nothing was changed."
		return
	fi
	say "Installed Rex $origin into $BIN_DIR."
	# Replacing the file does not change a server that is already running. It keeps running
	# the old binary until it stops, and nothing here restarts it.
	[ "$replacing" = 0 ] ||
		say "Rex servers that are already running keep the old version until they stop."
	if [ "$USER_MODE" = 1 ]; then
		user_setup
		return
	fi
	# The last lines name the way to start a server that works on this system. Where systemd
	# runs, any rex binary can set up a server that starts at boot, for the account that runs
	# `rex server install`:
	#
	#   Each account can set up its own Rex server, started at boot, with: rex server install
	#   The system services come with the rex package only. See https://pkgs.superlogical.com/rex/ to install it.
	#
	# Everywhere else, and with a release made before that command existed, the script names
	# `rex server start`. On FreeBSD, the rc.d scripts that start a server at boot come with the
	# package only. Amazon Linux 2 has systemd, but one too old for Rex's units (see
	# install_amzn2).
	if [ "$OS" = FreeBSD ] || on_amzn2 || ! systemd_running ||
		! has_server_install "$BIN_DIR/rex"; then
		say "Start a Rex server for your account with: rex server start"
		return
	fi
	say "Each account can set up its own Rex server, started at boot, with: rex server install"
	# An image-based system has no package to point at. Elsewhere, the package adds the system
	# services: one shared server, and the login server that starts one for each account.
	[ "$IMAGE_HOST" = 1 ] ||
		say "The system services come with the rex package only. See $REPO/ to install it."
}

# packaged_rex prints the name and version of the package that owns $BIN_DIR/rex, or nothing
# when no package owns it.
#
#   packaged_rex   # prints rex-0.1.0 on FreeBSD with the rex package installed
#
# install_tarball uses it to avoid overwriting a package's binary. After such an overwrite,
# the package database no longer matches the file:
#
#   $ pkg check -s rex
#   rex-0.1.0: checksum mismatch for /usr/local/bin/rex
#
# and the next upgrade of the package puts its own binary back.
#
# Only FreeBSD needs the check. Its rex package installs /usr/local/bin/rex, the same file that
# install_tarball writes. The Linux packages install /usr/bin/rex, so the archive never
# replaces their file. That includes Amazon Linux 2 and image-based systems, which can have
# the package too. --user writes to ~/.local/bin, which no package owns.
#
# pkg -N comes first because a new FreeBSD system has only the bootstrap pkg, which would stop
# to ask whether to install the real one. Without the real pkg, no package owns anything.
packaged_rex() {
	[ "$OS" = FreeBSD ] && [ "$USER_MODE" = 0 ] || return 0
	pkg -N >/dev/null 2>&1 || return 0
	pkg which -q "$BIN_DIR/rex" 2>/dev/null || true
}

# unpack_tarball_file unpacks the archive given to --tarball-file into $dir. It sets origin to
# the words the closing message uses for the archive:
#
#   Installed Rex from ./rex-linux-amd64.tar.gz into /home/alice/.local/bin.
#
# The script has no checksum to compare the file with, because it did not download it. The
# person who copied the file chose it, so the help asks them to check it.
#
# A dry run also unpacks the archive and runs `rex version` from it. Both touch only a
# temporary directory. They let the dry run catch a wrong archive early, and tell whether the
# new rex has `rex server install`.
unpack_tarball_file() {
	[ -f "$TARBALL_FILE" ] && [ -r "$TARBALL_FILE" ] ||
		die "cannot read $TARBALL_FILE, the archive --tarball-file names"
	say "+ unpack $TARBALL_FILE"
	tar -xzf "$TARBALL_FILE" -C "$dir" ||
		die "could not unpack $TARBALL_FILE. A Rex release archive is a .tar.gz."
	[ -f "$dir/rex" ] ||
		die "$TARBALL_FILE has no rex at its top level, so it is not a Rex release archive"
	# The person chose the archive, not the script, so it may be built for another system,
	# such as arm64 instead of amd64, or glibc on a musl system. Running it catches that
	# before it replaces a rex that works. `rex version` only prints the version.
	if ! "$dir/rex" version >/dev/null 2>&1; then
		die "the rex in $TARBALL_FILE does not run on this system. Check that the archive is for" \
			"$OS on $ARCH$([ ! -e "$MUSL_LOADER" ] || printf ' with musl'), such as" \
			"$(tarball_name). Nothing was installed or changed."
	fi
	origin="from $TARBALL_FILE"
}

# tarball_name prints the file name of the release archive built for this system. FreeBSD has
# one archive per architecture. Linux has two, because a binary built for glibc cannot start on
# a musl system such as Alpine. The script looks for musl's dynamic loader, because that file
# exists on every musl system, whatever the distribution calls itself.
#
#   tarball_name   # prints rex-linux-arm64-musl.tar.gz on Alpine for arm64
tarball_name() {
	if [ "$OS" = FreeBSD ]; then
		printf '%s\n' "rex-freebsd-$ARCH.tar.gz"
	elif [ -e "$MUSL_LOADER" ]; then
		printf '%s\n' "rex-linux-$ARCH-musl.tar.gz"
	else
		printf '%s\n' "rex-linux-$ARCH.tar.gz"
	fi
}

# download_tarball downloads the channel's archive for this system into $dir, checks its
# checksum, and unpacks it. It sets origin to the words the closing message uses for the
# release:
#
#   Installed Rex preview (1b6654811346488b696ded8f3c7e6701c57242f1) into /usr/local/bin.
#
# A dry run prints the download and downloads nothing.
download_tarball() {
	# There is no check for a download tool here, because one has already run. For --tarball
	# and --user, check_tools ran it. install_amzn2 also leads here, and pick_channel below
	# checks for it.
	#
	# A binary-only install keeps no repository file that names its channel. So the channel
	# that pick_channel keeps comes from the version of the rex binary this run replaces:
	#
	#   $ ~/.local/bin/rex version
	#   rex 0.1.0-preview.22
	#
	# version_channel turns 0.1.0-preview.22 into preview. OLD_CHANNEL stays empty when the
	# binary does not run, or when version_channel does not recognize its version, as with a
	# build from source. The run then uses DEFAULT_CHANNEL.
	OLD_CHANNEL=""
	if [ -x "$BIN_DIR/rex" ]; then
		OLD_CHANNEL=$(version_channel \
			"$("$BIN_DIR/rex" version 2>/dev/null | sed -n '1s/^rex //p')")
	fi
	api="$RELEASES/api/releases/rex"
	pick_channel "$api/@CHANNEL@" '"commit"'
	say "+ fetch $api/$CHANNEL"
	release=$(fetch "$api/$CHANNEL")
	commit=$(printf '%s' "$release" | sed -n 's/.*"commit":"\([0-9a-f]\{40\}\)".*/\1/p')
	file=$(tarball_name)
	# The release API returns JSON on a single line. Put each archive's entry on its own
	# line, then read the checksum from the entry for our file. This avoids requiring jq.
	want=$(printf '%s' "$release" | release_entries | grep "\"filename\":\"$file\"" |
		sed -n 's/.*"sha256":"\([0-9a-f]\{64\}\)".*/\1/p')
	[ -n "$want" ] || die "the $CHANNEL release has no $file"
	url="$RELEASES/download/rex/$CHANNEL/$commit/$file"
	say "+ fetch $url > $dir/$file"
	say "+ verify sha256 $want"
	if [ "$DRY_RUN" = 0 ]; then
		fetch "$url" >"$dir/$file"
		# FreeBSD uses sha256(1), which every FreeBSD release has. Its GNU-style sha256sum
		# is newer. sha256 -c fails when the file does not match the expected checksum.
		# It still prints the checksum, which the script does not need.
		if [ "$OS" = FreeBSD ]; then
			sha256 -q -c "$want" "$dir/$file" >/dev/null
		else
			printf '%s  %s\n' "$want" "$dir/$file" | sha256sum -c - >/dev/null
		fi || die "$file does not match the sha256 published for it"
		tar -xzf "$dir/$file" -C "$dir"
	fi
	origin="$CHANNEL ($commit)"
}

# has_server_install succeeds when the rex binary named by its argument has the
# `rex server install` command.
#
#   has_server_install "$HOME/.local/bin/rex" && "$HOME/.local/bin/rex" server install
#
# The exit status of `rex server install --help` cannot answer this. A rex without the command
# prints the help for `rex server` instead, and still exits 0:
#
#   $ rex server install --help
#   Manage the Rex server
#
#   Usage:
#     rex server [command] [flags]
#
# A rex with the command prints its own usage line, `rex server install [flags]`, so the check
# looks for that line in the output.
has_server_install() {
	"$1" server install --help 2>/dev/null | grep -q '^ *rex server install'
}

# systemd_running succeeds when systemd started this Linux system and is running it now. It
# fails on systems without systemd, and in a container that has systemd installed but started
# some other program first, which is how most containers run.
#
#   systemd_running || say "Start a server with: rex server start"
#
# systemd creates the directory /run/systemd/system while the system starts, and only when
# systemd is the program that starts it. systemd's own library checks the same directory, in
# sd_booted(). /run is empty when a container starts, so a container has the directory only
# when it runs systemd itself:
#
#   booted Debian host                      /run/systemd/system exists
#   docker run debian, systemd installed    /run/systemd/system is missing
#
# Two other checks look right but are not:
#
#   - `command -v systemctl` only says that systemd is installed. Containers often have it
#     without running it. The rex package recommends systemd, so apt brings it into Debian and
#     Ubuntu containers, and toolbx images ship it.
#   - Asking the account's systemd user manager, as `systemctl --user` does, also fails on a
#     host where systemd runs fine, such as in a shell that su started. There the person can
#     fix the problem, and `rex server install` says how. So the script still runs it there,
#     and stops when it fails.
systemd_running() { [ "$OS" = Linux ] && [ -d /run/systemd/system ]; }

# user_setup finishes a --user install, after install_tarball has put rex in BIN_DIR. It does
# two things:
#
#   1. It warns when typing `rex` would not run the new binary. Either BIN_DIR is not on PATH,
#      or another rex comes before it there.
#   2. It runs `rex server install`, which sets up the account's server to start at boot. On a
#      system where systemd is missing or not running, or if the new rex does not have that
#      command yet, it explains how to start a server by hand instead, and still succeeds.
#
# The script carries no service files of its own. Setting up the server is the job of
# `rex server install` alone, so the script and a person running that command by hand get the
# same result.
user_setup() {
	bin="$BIN_DIR/rex"
	case ":$PATH:" in
	*":$BIN_DIR:"*)
		# A rex that comes earlier on PATH, such as /usr/bin/rex from the package, would run
		# instead of this one when someone types rex.
		found=$(command -v rex 2>/dev/null || true)
		if [ -n "$found" ] && [ "$found" != "$bin" ]; then
			say "notice: 'rex' runs $found, which comes before $BIN_DIR on your PATH."
			say "Run $bin to use the Rex this script installed."
		fi
		;;
	*)
		say "notice: $BIN_DIR is not on your PATH, so typing 'rex' will not find it yet."
		say "Many systems add it when you log in, once the directory exists. If yours does"
		say "not, add this line to your shell's startup file, such as ~/.profile:"
		say "  export PATH=\"\$HOME/.local/bin:\$PATH\""
		;;
	esac
	# rex server install sets up systemd units, so it always fails on a system without
	# systemd, such as FreeBSD or Alpine. That failure is expected there, and the person can
	# do nothing about it, so the script does not run the command on those systems at all.
	#
	# The script checks the system first instead of looking at the command's exit status.
	# On a system with systemd, a failure means something the person can fix, such as a
	# unit file that someone else wrote. That failure still stops the script below.
	#
	# The notice is the same on FreeBSD. The FreeBSD package's login server is a separate
	# service that serves logins for every account. It does not start a server for this
	# account.
	if [ "$OS" != Linux ] || ! command -v systemctl >/dev/null 2>&1; then
		say "rex server install needs systemd, which this system does not have, so nothing"
		say "starts a server for your account at boot. Start one with: $bin server start"
		return
	fi
	# Containers often have systemctl without running systemd. `rex server install` always
	# fails there, and nothing the person does inside the container can change that, so the
	# script treats it like a system without systemd:
	#
	#   rex server install needs systemd, which is installed but not running here, as in
	#   most containers. So nothing starts a server for your account at boot. Start one
	#   with: /home/alice/.local/bin/rex server start
	#
	# See systemd_running for how the script tells the two cases apart.
	if ! systemd_running; then
		say "rex server install needs systemd, which is installed but not running here, as in"
		say "most containers. So nothing starts a server for your account at boot. Start one"
		say "with: $bin server start"
		return
	fi
	# A dry run that would download the archive has no new rex to ask, so it prints the
	# command along with when it would run. A dry run with --tarball-file has unpacked one.
	if [ "$DRY_RUN" = 1 ] && [ ! -x "$dir/rex" ]; then
		say "+ $bin server install"
		say "  (only on Linux with systemd, and only if the downloaded rex has this command."
		say "  If it does not, the script says how to start a server by hand.)"
		return
	fi
	# A dry run never installed the new rex, so BIN_DIR still holds the old one, or nothing.
	# Ask the unpacked copy instead.
	probe_bin=$bin
	[ "$DRY_RUN" = 0 ] || probe_bin="$dir/rex"
	if has_server_install "$probe_bin"; then
		run "$bin" server install ||
			die "rex is installed in $BIN_DIR, but '$bin server install' failed. Its message" \
				"above says why. Fix that, then run '$bin server install' again."
		return
	fi
	say "This rex has no 'rex server install' command, so nothing starts a server for you at"
	say "boot. A newer release adds it, and running this script again then sets it up. Until"
	say "then, start a server for your account with: $bin server start"
}

# on_amzn2 succeeds on Amazon Linux 2. The two Amazon Linux releases share an ID in
# /etc/os-release and differ only in VERSION_ID:
#
#   Amazon Linux 2      ID="amzn"  VERSION_ID="2"
#   Amazon Linux 2023   ID="amzn"  VERSION_ID="2023"
#
# Amazon Linux 2023 uses the Rex repository like any other dnf system. Only 2 needs the
# tarball.
on_amzn2() { [ "$ID" = amzn ] && [ "${VERSION_ID:-}" = 2 ]; }

# install_amzn2 installs the rex binary on Amazon Linux 2, as --tarball does. The binary runs
# fine there, but the Rex package does not, for three reasons:
#
#   - rpm 4.11 cannot verify a signature made by the Rex signing subkey. It reports NOKEY,
#     and yum refuses the package even after importing rex.asc.
#   - yum 3 has no --refresh option, and install_yum upgrades Rex with it.
#   - systemd 219 ignores RuntimeDirectoryPreserve=, so stopping rex.service would delete the
#     socket that rex.socket holds.
#
# Amazon Linux 2 reached the end of its support on 2026-06-30, so we do not plan to fix these.
#
# Older versions of this script sent Amazon Linux 2 to install_yum. That wrote
# /etc/yum.repos.d/rex.repo, and then yum failed to install the package. The file may still be
# there:
#
#   [rex]
#   name=Rex (stable)
#   baseurl=https://pkgs.superlogical.com/rex/rpm/stable/$basearch
#   ...
#
# It does no harm, since yum still installs and updates other packages with it in place. But
# it is of no use either, so the script removes it. The one exception is a system where a rex
# package did get installed, for example with --nogpgcheck. There the file stays, because it
# belongs to that install, and the script explains that it updates /usr/local/bin/rex and not
# the package.
install_amzn2() {
	say "notice: Amazon Linux 2 reached the end of its support on 2026-06-30, and the Rex"
	say "package repository does not work with its rpm and systemd. So this script installs"
	say "only the rex binary, into /usr/local/bin, as --tarball does. There are no systemd"
	say "services and no login server. Run this script again to update Rex."
	# Only a file that points at the Rex repository counts. One that someone wrote for another
	# purpose under the same name is left alone.
	repo_file=/etc/yum.repos.d/rex.repo
	if grep -qF "$PACKAGE_HOST/rex/rpm/" "$repo_file" 2>/dev/null; then
		if rpm -q rex >/dev/null 2>&1; then
			say "notice: the rex package is installed too, so $repo_file stays."
			say "Its services run /usr/bin/rex, which this script does not update. To keep only"
			say "the binary in /usr/local/bin, remove the package with 'sudo yum remove rex'."
		else
			say "An earlier run of this script left $repo_file behind."
			say "yum cannot install Rex from it on Amazon Linux 2, so it is removed."
			run $SUDO rm -f "$repo_file"
		fi
	fi
	# The amazonlinux:2 container image has no tar or gzip, which unpacking the archive needs.
	# Every Amazon Linux 2 machine has yum, so install them first, as install_apt does with
	# curl on a minimal Debian.
	if ! command -v tar >/dev/null 2>&1 || ! command -v gzip >/dev/null 2>&1; then
		run $SUDO yum install -y tar gzip
	fi
	install_tarball
}

# install_image_host installs the rex binary on a booted image-based system, where IMAGE_HOST is
# 1. The check near the top of the script has already turned on --user or --tarball. This says
# why, cleans up after older versions of the script, and then runs install_tarball. For an
# ordinary account on Bluefin, it starts with:
#
#   notice: Bluefin (Version: 44.20261111.1) is an image-based system that keeps /usr
#   read-only, so the rex package cannot be installed here.
#   Installing Rex for your account instead, into ~/.local/bin, as --user does.
#
# Older versions of this script sent these systems to install_yum. It wrote
# /etc/yum.repos.d/rex.repo, and then dnf refused to install the package. The file does nothing
# useful here, so root removes it, as install_amzn2 does. An ordinary account would need sudo,
# which this path never uses, so the script prints the command instead:
#
#   An earlier run of this script left /etc/yum.repos.d/rex.repo behind. It cannot install Rex here.
#   Remove it with: sudo rm /etc/yum.repos.d/rex.repo
#
# The file stays when the rex package is installed, because then it belongs to that package.
# That happens when someone layers rex with rpm-ostree or builds it into their own image. Then
# the script installs nothing at all, and says so:
#
#   Rex 0.1.0~preview.17-1 is already installed, from the rex package in this system's image.
#   System updates keep it up to date, so this script installs nothing.
install_image_host() {
	# The rex package can already be part of the system, built into a custom image or layered
	# with rpm-ostree. Then a second rex would only get in the way. ~/.local/bin usually comes
	# before /usr/bin on PATH, so typing `rex` would run the copy this script installed, while
	# the package's services run /usr/bin/rex. The two would drift apart, because system
	# updates upgrade only the package. Anyone who wants a second copy anyway can pass --user or
	# --tarball, which skip this function.
	PKG=rpm
	have=$(rex_version)
	if [ -n "$have" ]; then
		say "Rex $have is already installed, from the rex package in this system's image."
		say "System updates keep it up to date, so this script installs nothing."
		# A run made before the package was there may have left a copy that hides it:
		#
		#   An earlier run of this script put a second rex in /var/home/alice/.local/bin. ...
		#     /var/home/alice/.local/bin/rex server uninstall && rm ... && rex server install
		#
		# If `rex server install` set up a server with that copy, its units start that copy.
		# So the command removes the units before the binary, then sets up the package's.
		if [ -e "$BIN_DIR/rex" ]; then
			say "An earlier run of this script put a second rex in $BIN_DIR. Where that comes"
			say "first on PATH, 'rex' runs it instead of the package's rex. To remove it, run:"
			# Only an account's own copy can have units, and only where systemd runs.
			if [ "$USER_MODE" = 1 ] && systemd_running; then
				say "  $BIN_DIR/rex server uninstall && rm $BIN_DIR/rex && rex server install"
			else
				say "  rm $BIN_DIR/rex"
			fi
		elif systemd_running; then
			say "Each account can set up its own Rex server, started at boot, with: rex server install"
		else
			say "Start a Rex server for your account with: rex server start"
		fi
		return
	fi
	say "notice: ${PRETTY_NAME:-This system} is an image-based system that keeps /usr"
	say "read-only, so the rex package cannot be installed here."
	if [ "$USER_MODE" = 1 ]; then
		say "Installing Rex for your account instead, into ~/.local/bin, as --user does."
	else
		say "Installing only the rex binary instead, into /usr/local/bin, as --tarball does."
	fi
	# Only a file that points at the Rex repository counts. One that someone wrote for another
	# purpose under the same name is left alone.
	repo_file=/etc/yum.repos.d/rex.repo
	if grep -qF "$PACKAGE_HOST/rex/rpm/" "$repo_file" 2>/dev/null &&
		! rpm -q rex >/dev/null 2>&1; then
		say "An earlier run of this script left $repo_file behind. It cannot install Rex here."
		if [ "$USER_MODE" = 1 ]; then
			say "Remove it with: sudo rm $repo_file"
		else
			run rm -f "$repo_file"
		fi
	fi
	install_tarball
}

# glibc_version prints the version of the system's glibc, such as 2.26, or nothing when it
# cannot tell.
#
#   glibc_version   # prints 2.26 on Amazon Linux 2
#
# It asks getconf first, which every glibc system has. The version is the last word:
#
#   $ getconf GNU_LIBC_VERSION
#   glibc 2.26
#
# ldd is the fallback. The first line of its output also ends with the version, whatever the
# distribution puts before it:
#
#   $ ldd --version
#   ldd (GNU libc) 2.26
#   ldd (Ubuntu GLIBC 2.31-0ubuntu9.16) 2.31
#
# On a system without glibc, both commands fail or print something else. musl's ldd prints
# "musl libc (aarch64)", for example. So the result is printed only when it looks like a
# version.
#
# The output is read with last_word, which uses only the shell, not awk, sed or head. The
# script runs this on every Linux system before it checks which tools are installed, and some
# minimal container images, such as opensuse/tumbleweed, have no awk. Because the script runs
# with set -e, one missing tool here would stop it before it installed anything, on a system
# where Rex works. For the same reason, a command that fails here leaves the version empty
# instead of stopping the script, and check_glibc treats an empty version as unknown.
glibc_version() {
	v=$(getconf GNU_LIBC_VERSION 2>/dev/null | last_word) || v=""
	[ -n "$v" ] || v=$(ldd --version 2>/dev/null | last_word) || v=""
	# A version is digits and dots, with a dot somewhere in the middle. The first pattern
	# rejects anything else, such as "(aarch64)", ".26", or "2.", by printing nothing.
	case "$v" in
	*[!0-9.]* | .* | *.) ;;
	*.*) printf '%s\n' "$v" ;;
	esac
}

# last_word prints the last word of the first line of its input, and ignores the other lines.
# Words are separated by spaces and tabs, so it prints the same word as awk '{ print $NF }'
# would print for that line. With empty input, it prints nothing.
#
#   printf 'glibc 2.26\n' | last_word                     # prints 2.26
#   printf 'ldd (GNU libc) 2.26\nCopyright\n' | last_word   # prints 2.26
#   printf '' | last_word                                 # prints nothing
#
# The body is in parentheses instead of braces, so it runs in a subshell. Its changes to IFS
# and to set -f then end when it returns, and the rest of the script never sees them. set -f
# turns off file name expansion, so a word such as "*" is printed as it is, instead of being
# replaced by the names of the files in the current directory.
last_word() (
	IFS=' 	'
	set -f
	line="" w=""
	# read fails at the end of the input even when it did read a final line that had no
	# newline. So it stops only when the line it read is empty too.
	read -r line || [ -n "$line" ] || exit 0
	# The loop does nothing with each word. Once it ends, w holds the last one.
	for w in $line; do :; done
	printf '%s\n' "$w"
)

# version_older succeeds when the version in its first argument is older than the one in its
# second. It compares the first two numbers, which is all a glibc version has, and ignores a
# third if there is one. Both arguments must be versions as glibc_version prints them.
#
#   version_older 2.17 2.26   # succeeds: 17 is less than 26
#   version_older 2.28 2.26   # fails
#   version_older 2.26 2.26   # fails, because the same version is not older
version_older() {
	a_major=${1%%.*} a_rest=${1#*.}
	b_major=${2%%.*} b_rest=${2#*.}
	a_minor=${a_rest%%.*} b_minor=${b_rest%%.*}
	[ "$a_major" -lt "$b_major" ] ||
		{ [ "$a_major" -eq "$b_major" ] && [ "$a_minor" -lt "$b_minor" ]; }
}

# check_glibc stops the script when the system's glibc is older than GLIBC_MIN. The script
# runs it before anything changes on the system, so a machine that cannot run Rex is left as
# it was. On CentOS 7, it prints:
#
#   error: CentOS Linux 7 (Core) has glibc 2.17, but Rex needs glibc 2.26 or newer. Nothing
#   was installed or changed.
#
# When the version cannot be read, the script carries on instead of stopping. The check is
# only there to give a clear message early. Without it, the package manager still refuses a
# package that needs a newer glibc. Stopping on a version the script failed to read would turn
# away systems where Rex works.
check_glibc() {
	# FreeBSD has no glibc, and musl systems get the musl binary, so neither is checked.
	[ "$OS" = Linux ] && [ ! -e "$MUSL_LOADER" ] || return 0
	have=$(glibc_version)
	[ -n "$have" ] || return 0
	version_older "$have" "$GLIBC_MIN" || return 0
	die "${PRETTY_NAME:-this system} has glibc $have, but Rex needs glibc $GLIBC_MIN or newer." \
		"Nothing was installed or changed."
}

# check_tools stops the script if a command it will need is missing. It runs before the script
# changes or downloads anything. Most systems have every command it looks for, but minimal
# container images often do not:
#
#   fedora-minimal:43, ubi9-minimal, amazonlinux:2023   no tar
#   oraclelinux:9-slim                                  no gzip
#   ubi9/ubi-micro                                      no sed, grep, curl, or package manager
#
# Without this check, the script would stop at the first missing command, with only the shell's
# "command not found". By then it may have downloaded the archive or written a repository file.
# A command missing from the middle of a pipeline is worse. The pipeline prints nothing, and the
# script goes on to report a different problem.
#
# The message names every missing command at once, so one round of installing fixes them all.
# When the system has a package manager, the message also suggests the command to run:
#
#   # As root on ubi9-minimal, with --tarball:
#   error: this script needs tar and gzip, which this system does not have. Install them, such
#   as with 'microdnf install -y tar gzip', then run this script again. Nothing was installed
#   or changed.
#
#   # As an ordinary account on fedora-minimal, with --user:
#   error: this script needs tar and gzip, which this system does not have. Ask an
#   administrator to install them, such as with 'sudo dnf install -y tar gzip', then run this
#   script again. Nothing was installed or changed.
#
#   # On ubi9/ubi-micro, which has no package manager to suggest:
#   error: this script needs sed and grep, which this system does not have. Install them, then
#   run this script again. Nothing was installed or changed.
#
# The script does not install the missing commands itself. --tarball promises to install only
# the rex binary, and when someone keeps an image small on purpose, adding packages to it is
# their choice. Amazon Linux 2 is the one exception. The script picks the binary install there
# without being asked, so install_amzn2 installs tar and gzip with yum first.
#
# Which commands it looks for depends on how Rex is installed:
#
#   every install          sed and grep, to read downloads and command output, and mktemp
#                          and install, to write files
#   binary only            also tar and gzip, to unpack the archive
#   binary, downloaded     also curl or wget to download the archive, and sha256sum to check
#                          it. FreeBSD uses fetch(1) and sha256(1) instead, which its base
#                          system always has.
#
# A package install needs curl or wget as well, but install_apt installs curl when neither is
# there. So for packages, pick_channel checks for a download tool instead, just before the first
# download. Commands that only one package manager's path uses, such as awk and gpg for pacman,
# are not checked. Every system with that package manager has them.
check_tools() {
	need="sed grep mktemp install"
	if [ "$TARBALL" = 1 ] || [ "$USER_MODE" = 1 ] || [ -n "$TARBALL_FILE" ]; then
		need="$need tar gzip"
		if [ -z "$TARBALL_FILE" ]; then
			# "curl" stands for any download tool that fetch can use, so the loop below asks
			# have_downloader about it, and the message spells it "curl or wget".
			need="$need curl"
			[ "$OS" = FreeBSD ] || need="$need sha256sum"
		fi
	fi
	missing="" packages=""
	for tool in $need; do
		if [ "$tool" = curl ]; then
			! have_downloader || continue
		else
			! command -v "$tool" >/dev/null 2>&1 || continue
		fi
		missing="${missing:+$missing }$tool"
		# packages lists what to install for the suggested command, each package once.
		# mktemp, install, and sha256sum all come from coreutils. Every other command here
		# comes from a package of the same name on each distribution the suggestion covers.
		case "$tool" in
		mktemp | install | sha256sum) pkg=coreutils ;;
		*) pkg=$tool ;;
		esac
		case " $packages " in
		*" $pkg "*) ;;
		*) packages="${packages:+$packages }$pkg" ;;
		esac
	done
	[ -n "$missing" ] || return 0

	# Spell the list as a sentence: "tar", "tar and gzip", "sed, grep, and curl or wget". The
	# names are the script's own and have no spaces, so $missing splits safely.
	# shellcheck disable=SC2086
	set -- $missing
	count=$#
	list=""
	while [ $# -gt 0 ]; do
		word=$1
		[ "$word" != curl ] || word="curl or wget"
		if [ -z "$list" ]; then
			list=$word
		elif [ $# -eq 1 ] && [ "$count" -eq 2 ]; then
			list="$list and $word"
		elif [ $# -eq 1 ]; then
			list="$list, and $word"
		else
			list="$list, $word"
		fi
		shift
	done
	if [ "$count" -eq 1 ]; then them=it; else them=them; fi

	# Suggest an install command for the first package manager found. microdnf comes after dnf
	# because images that have both, such as fedora-minimal, are usually managed with dnf.
	# ubi-micro has no package manager, so the message suggests no command there.
	install_cmd=""
	for manager in apt-get dnf microdnf tdnf yum zypper apk pacman; do
		command -v "$manager" >/dev/null 2>&1 || continue
		case "$manager" in
		apt-get | dnf | microdnf | tdnf | yum | zypper) install_cmd="$manager install -y $packages" ;;
		apk) install_cmd="apk add $packages" ;;
		pacman) install_cmd="pacman -S --needed $packages" ;;
		esac
		break
	done
	# An ordinary account needs sudo to install packages. This asks id -u instead of reading
	# SUDO, because --user leaves SUDO empty even for an ordinary account.
	[ -z "$install_cmd" ] || [ "$(id -u)" = 0 ] || install_cmd="sudo $install_cmd"
	if [ "$USER_MODE" = 1 ] && [ "$(id -u)" != 0 ]; then
		how="Ask an administrator to install $them"
	else
		how="Install $them"
	fi
	if [ -n "$install_cmd" ]; then
		how="$how, such as with '$install_cmd',"
	else
		how="$how,"
	fi
	# When only a download tool is missing, the archive can come from another machine instead.
	# --tarball-file still needs every other command on the list, so the message offers it
	# only in that case.
	alt=""
	[ "$missing" != curl ] ||
		alt=" Or download $(tarball_name) on another machine and pass it with --tarball-file."
	die "this script needs $list, which this system does not have. $how then run this" \
		"script again.$alt Nothing was installed or changed."
}

# explain_other lists the ways to install Rex on distributions without a Rex repository.
explain_other() {
	say "Rex has no package repository for ${PRETTY_NAME:-$ID}. Options:"
	case "$IDS" in
	*" nixos "*) say "  - Nix: use the Rex flake, which provides the rex package and a NixOS module" ;;
	esac
	say "  - Run this script with --tarball to install the rex binary into /usr/local/bin:"
	say "      curl -fsSL $REPO/install.sh | sh -s -- --tarball"
	exit 1
}

# Every install below writes a repository file or a binary, so the checks for missing tools
# and for an old glibc come first.
check_tools
check_glibc

# The image-based check near the top of the script turned on --user or --tarball, so this must
# come before the check for those. The notice is printed here and not up there, because it
# names the system, and the script had not read /etc/os-release yet.
if [ "$IMAGE_HOST" = 1 ]; then
	install_image_host
	exit 0
fi

if [ "$TARBALL" = 1 ] || [ "$USER_MODE" = 1 ] || [ -n "$TARBALL_FILE" ]; then
	install_tarball
	exit 0
fi

# Amazon Linux 2 also matches the amzn case below, which is for Amazon Linux 2023.
if on_amzn2; then
	install_amzn2
	exit 0
fi

# Alpine is matched by ID alone, not ID_LIKE. Distributions built on Alpine, such as
# postmarketOS, have not been tested with the Rex repository, so they get explain_other. It
# offers --tarball, which installs the musl binary there.
#
# Arch is matched by ID_LIKE too, which covers Arch Linux ARM, Manjaro, EndeavourOS, CachyOS,
# and Garuda. Omarchy says it is Arch itself, so install_pacman checks for it separately.
# SteamOS also says it is like Arch, but its system files are read-only and each SteamOS
# update replaces them, so a package installed there would not last. Its case comes first so
# that the Arch case never sees it.
case "$IDS" in
*" freebsd "*) install_pkg ;;
*" debian "* | *" ubuntu "*) install_apt ;;
*" rhel "* | *" amzn "* | *" fedora "* | *" centos "* | *" rocky "* | *" almalinux "* | *" ol "*)
	install_yum ;;
*" suse "* | *" opensuse "* | *" sles "*) install_zypper ;;
*" steamos "*) explain_other ;;
*" arch "*) install_pacman ;;
*) if [ "$ID" = alpine ]; then install_apk; else explain_other; fi ;;
esac

if [ "$DRY_RUN" = 1 ]; then
	say "Dry run: nothing was changed."
	exit 0
fi

# The closing message depends on what was installed before. A run that found the newest rex
# already installed says so. An upgrade names both versions. So does a switch to another
# channel, which also says when it installed an older build:
#
#   Upgraded Rex from 1.2.0~alpha.213 to 1.2.0~alpha.214.
#   Switched Rex to the preview channel, and upgraded it from 1.2.0~alpha.213 to
#   1.2.0~preview.3.
#   Switched Rex to the snapshot channel, and moved it from 1.2.0~preview.3 to
#   1.2.0~alpha.210, an older build.
#
# Only a first install explains how to start the services, because an upgrade leaves them as
# the user set them up.
NEW_VERSION=$(rex_version)
switched=""
! switching_channel || switched="Switched Rex to the $CHANNEL channel, and"
if [ -n "$OLD_VERSION" ] && [ "$OLD_VERSION" = "$NEW_VERSION" ]; then
	# After a switch, the repository file points at the new channel, so "Nothing changed"
	# would not be true, even though rex kept its version.
	if [ -n "$switched" ]; then
		say "Rex $NEW_VERSION was already installed. Its updates now come from the $CHANNEL channel."
	else
		say "Rex $NEW_VERSION was already installed. Nothing changed."
	fi
	exit 0
fi
if [ -n "$OLD_VERSION" ]; then
	# A run on the same channel can install a lower version too. apt's pin and pacman's named
	# target both install the channel's version, even when a newer rex was installed some
	# other way. So the message checks how the two versions sort instead of assuming an
	# upgrade. verb finishes a switch message, and Verb starts a message of its own:
	#
	#   Switched Rex to the snapshot channel, and moved it from 0.1.0 to 0.1.0~alpha.2460, ...
	#   Moved Rex from 0.1.0 to 0.1.0~alpha.2460, an older build.
	case "$(version_order "$OLD_VERSION" "$NEW_VERSION")" in
	'<') verb=upgraded Verb=Upgraded older="" ;;
	'>') verb=moved Verb=Moved older=", an older build" ;;
	*) verb=changed Verb=Changed older="" ;;
	esac
	if [ -n "$switched" ]; then
		say "$switched $verb it from $OLD_VERSION to $NEW_VERSION$older."
	else
		say "$Verb Rex from $OLD_VERSION to $NEW_VERSION$older."
	fi
	# Without systemd running, the package's services never ran, so there is nothing to
	# restart. Servers started by hand keep running the old binary.
	if [ "$ID" != freebsd ] && [ "$ID" != alpine ] && ! systemd_running; then
		say "Rex servers that are already running keep the old version until they stop."
		exit 0
	fi
	# pkg stops any process a package script leaves running, so the FreeBSD package cannot
	# restart the services the way the Linux packages do.
	if [ "$ID" = freebsd ]; then
		say "Rex services that were running keep the old version until you restart them, with"
		say "'service rex restart' or 'service rex_login_server restart'."
		exit 0
	fi
	# The package's upgrade script restarts the services that were running and leaves
	# stopped ones stopped. The login server starts a separate server for each account, and
	# those keep running across its restart so that their sessions survive. They stay on the
	# old version until their sessions end.
	say "Rex services that were running have restarted. Servers the login server started"
	say "keep the old version until their sessions end."
	exit 0
fi
# The systemd services cannot start where systemd is not running, as in most containers. A
# server for the account, started by hand, still works there. The script cannot tell such a
# container from a Containerfile build of an image that will boot systemd, such as a bootc
# image. `systemctl enable` without --now works in that build, so the last two lines are for
# it:
#
#   Rex is installed. Its services need systemd, which is not running here, as in most
#   containers. Start a Rex server for your account with: rex server start
#   In an image that boots systemd, enable a service instead, such as with:
#     systemctl enable rex-login-server.service
if [ "$ID" != freebsd ] && [ "$ID" != alpine ] && ! systemd_running; then
	say "Rex is installed. Its services need systemd, which is not running here, as in most"
	say "containers. Start a Rex server for your account with: rex server start"
	say "In an image that boots systemd, enable a service instead, such as with:"
	say "  systemctl enable rex-login-server.service"
	exit 0
fi
say "Rex is installed. Its services are installed but not running. Start one of them:"
if [ "$ID" = freebsd ]; then
	# The same commands as the package's own message, which pkg printed above.
	say "  sysrc rex_enable=YES && service rex start  # one server, as the rex account"
	say "  sysrc rex_login_server_enable=YES && service rex_login_server start"
	say "      # one server per account"
	say "To use the first one, an account must be in the rex group: pw groupmod rex -m <user>"
	say "The login server reads its accounts from /usr/local/etc/rex/accounts.jsonc."
	exit 0
fi
if [ "$ID" = alpine ]; then
	# rc-update adds the service to OpenRC's default runlevel, so it starts at every boot.
	say "  rc-update add rex default && rc-service rex start  # one server, as the rex user"
	say "  rc-update add rex-login-server default && rc-service rex-login-server start"
	say "      # one server per account"
else
	say "  sudo systemctl enable --now rex.service               # one server, as the rex user"
	say "  sudo systemctl enable --now rex-login-server.service  # one server per account"
	say "  rex server install                                    # your own server, no sudo needed"
fi
say "The login server reads its accounts from /etc/rex/accounts.jsonc."
