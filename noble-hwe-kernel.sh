#!/usr/bin/env bash
#
# Install the HWE kernel (linux-generic-hwe-24.04) on a node running Ubuntu 24.04 (noble).
# Derived from noble-upgrade.sh: only its 'after' step (HWE kernel installation) is kept.
# The jammy -> noble release upgrade, puppet and the apt repos juggling are not needed for
# nodes that are already on noble.
#
# Usage: noble-hwe-kernel.sh install|status [expected_kernel_version]
#   install - apt update, upgrade, install linux-generic-hwe-24.04; reports if a reboot is needed
#   status  - show the running kernel, the installed kernels and the held packages
#
# The optional expected_kernel_version (e.g. 7.0.0) makes 'install' fail if the installed
# HWE kernel is not of that version.
#
# Run as root on the node, e.g.:
#   ssh root@node 'bash -s -- install 7.0.0' < noble-hwe-kernel.sh

set -euo pipefail

readonly HWE_PACKAGE='linux-generic-hwe-24.04'

# No debconf dialogs
export DEBIAN_FRONTEND=noninteractive
# needrestart: only list daemons using outdated libraries, don't ask or restart them
export NEEDRESTART_MODE=l
# Keep locally modified config files
readonly APT_OPTIONS=(-y -o Dpkg::Options::=--force-confdef -o Dpkg::Options::=--force-confold)

function die() {
  echo "ERROR: $*" >&2
  exit 1
}

function codename() {
  (. /etc/os-release && echo "${VERSION_CODENAME}")
}

function status() {
  echo "Running kernel: $(uname -r)"
  echo "Installed kernel images:"
  dpkg-query -W -f='${db:Status-Abbrev} ${Package} ${Version}\n' 'linux-image-*' \
    | awk '$1 == "ii" && $2 ~ /^linux-image-[0-9]/ {print "  " $2 " " $3}'
  echo "Held packages: $(apt-mark showhold | tr '\n' ' ')"
  if [[ -f /var/run/reboot-required ]]; then
    echo "Reboot required: yes"
  else
    echo "Reboot required: no"
  fi
}

function install_kernel() {
  local expected_version="${1:-}"

  [[ "$(codename)" == noble ]] || die "expected noble, got $(codename)"
  getent hosts archive.ubuntu.com >/dev/null \
    || getent hosts mirror.hetzner.com >/dev/null \
    || die "DNS does not work; check /etc/resolv.conf and the local resolver"

  apt-get update
  apt-get upgrade "${APT_OPTIONS[@]}"

  local candidate
  candidate="$(apt-cache policy "${HWE_PACKAGE}" | awk '/Candidate:/ {print $2}')"
  [[ -n "${candidate}" && "${candidate}" != '(none)' ]] || die "${HWE_PACKAGE} has no installation candidate"
  if [[ -n "${expected_version}" && "${candidate}" != "${expected_version}"* ]]; then
    die "${HWE_PACKAGE} candidate is ${candidate}, expected ${expected_version}.*"
  fi

  echo "Installing ${HWE_PACKAGE} ${candidate}"
  apt-get install "${APT_OPTIONS[@]}" "${HWE_PACKAGE}"

  status
  echo "Done. Reboot to boot into the new kernel."
}

function main() {
  [[ "$(id -u)" -eq 0 ]] || die "run as root"

  case "${1:-}" in
    install) install_kernel "${2:-}" ;;
    status) status ;;
    *)
      echo "Usage: $0 install|status [expected_kernel_version]" >&2
      exit 2
      ;;
  esac
}

main "$@"
