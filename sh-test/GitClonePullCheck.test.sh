#!/bin/sh
## Offline check of git/clonePull: a failed clone removes nothing the call did not make.
## The origin is a local repository in this check's own rig.
## Rows: a new path is cloned; a failed clone into a folder that already stands keeps its files and exits non-zero;
## a failed clone of a new path leaves nothing behind.
## Run as `sh GitClonePullCheck.test.sh`. RIG_CLONE_PULL_PKG names another package tree to read.
set -u
rigPkg="${RIG_CLONE_PULL_PKG:-$( cd "$( dirname "$0" )/.." && pwd )}"
rigCommand="$rigPkg/host/tarball/share/myx.common/bin/git/clonePull.Common"
rigRefuse(){ echo "⛔ ERROR: $1 -- refusing to report a result" >&2 ; exit 1 ; }
[ -f "$rigCommand" ] || rigRefuse "no command at $rigCommand"
sh -n "$rigCommand" || rigRefuse "the command does not parse"

## outside any source tree, so the rig's own git may write
rigWork="$( mkdir -p "${MMDAPP:?}/.local/temp" && mktemp -d "$MMDAPP/.local/temp/GitClonePullCheck.XXXXXX" )" || exit 1
trap 'rm -rf -- "$rigWork"' EXIT
git init -q -b main "$rigWork/origin" && git -C "$rigWork/origin" -c user.name=rig -c user.email=rig@rig.test commit -q --allow-empty -m rig || rigRefuse "the origin repository cannot be made"

rigFailCount=0
rigAssert(){ ## what is asserted, got, want
	if [ "$2" = "$3" ] ; then
		echo "ok   $1"
	else
		echo "FAIL $1: got $2, want $3" ; rigFailCount=$(( rigFailCount + 1 ))
	fi
}
rigClone(){ ## target, origin
	sh -c '. "$0" ; GitClonePull "$1" "$2" main' "$rigCommand" "$1" "$2" > /dev/null 2>&1
	echo "$?"
}

rigAssert "a new path is cloned" "$( rigClone "$rigWork/fresh" "$rigWork/origin" )" 0
mkdir -p "$rigWork/kept/nested" && echo work > "$rigWork/kept/nested/file"
rigAssert "a clone into a folder holding files fails" "$( rigClone "$rigWork/kept" "$rigWork/origin" )" 1
rigAssert "and its files stay" "$( cat "$rigWork/kept/nested/file" 2>/dev/null || echo gone )" work
mkdir "$rigWork/empty"
rigAssert "a clone from a missing origin fails" "$( rigClone "$rigWork/empty" "$rigWork/no-origin" )" 1
rigAssert "and an empty folder that stood before stays" "$( [ -d "$rigWork/empty" ] && echo stays || echo gone )" stays
rigAssert "a failed clone of a new path fails" "$( rigClone "$rigWork/never/made" "$rigWork/no-origin" )" 1
rigAssert "and leaves no folder" "$( [ -e "$rigWork/never/made" ] && echo left || echo none )" none

[ "$rigFailCount" = 0 ] || { echo "$rigFailCount check(s) failed" ; exit 1 ; }
echo "GIT_CLONE_PULL: OK"
