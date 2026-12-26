#!/bin/sh

## Offline check of lib/installEnsurePackage.FreeBSD: an install that never ends is ended and fails.
## pkg can restart itself for its own upgrade with no end, so the call runs under timeout(1).
## pkg and timeout are stand-ins: no package and no host is touched.

set -eu

mkdir -p "${MMDAPP:?}/.local/temp"
rigWork="$( mktemp -d "$MMDAPP/.local/temp/InstallEnsurePackageBoundCheck.XXXXXX" )"
trap 'rm -rf "$rigWork"' EXIT
printf '%s\n' '#!/bin/sh' '[ "$1" != info ]' > "$rigWork/pkg"
printf '%s\n' '#!/bin/sh' 'echo "$*" > "$RIG_LOG"' 'exit 124' > "$rigWork/timeout"
chmod 755 "$rigWork/pkg" "$rigWork/timeout"

rigStatus=0
PATH="$rigWork:$PATH" RIG_LOG="$rigWork/log" sh -c '
	UserRequireRoot(){ :; }
	OsGetUtilityPackage(){ echo "$1"; }
	. "$1"
	InstallEnsurePackage rig-tool
' rig-shell "$( dirname "$0" )/../host/tarball/share/myx.common/bin/lib/installEnsurePackage.FreeBSD" > /dev/null 2>&1 || rigStatus=$?

rigFail=0
rigAssert(){
	if [ "$2" = "$3" ] ; then echo "ok   $1" ; else echo "FAIL $1: got $2, want $3" ; rigFail=1 ; fi
}
rigAssert "the install runs under a time limit" "$( cat "$rigWork/log" 2>/dev/null || echo none )" "-k 60 1800 pkg install -y rig-tool"
rigAssert "and an install ended by the limit fails" "$rigStatus" 124
[ "$rigFail" = 0 ] || exit 1
echo "INSTALL_ENSURE_PACKAGE_BOUND: OK"
