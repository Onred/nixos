#!/usr/bin/env bash
set -euo pipefail
[[ $1 == work && $2 == release && $3 == end && $4 == shutdown ]] || exit 0

# Only hold libvirt until the powered-off files have been cloned.
umask 077
cd /var/lib/libvirt
uuid=$(xmllint --nonet --xpath 'string(/domain/uuid)' qemu/work.xml)
[[ $uuid =~ ^[0-9a-f-]{36}$ && -s swtpm/$uuid/tpm2/tpm2-00.permall ]]

copy=$(mktemp -d /var/lib/work-backup.XXXXXXXX)
trap 'rm -rf -- "$copy"' EXIT
cp -a --parents --reflink=always images/work.qcow2 "$copy"
cp -a --parents qemu/work.xml qemu/nvram/work_VARS.qcow2 "swtpm/$uuid" "$copy"
trap - EXIT
systemctl start --no-block "work-backup@${copy##*.}.service"
