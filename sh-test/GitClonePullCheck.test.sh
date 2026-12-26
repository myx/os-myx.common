#!/bin/sh
## Offline check of git/clonePull: it pulls unattended, so a folder in the way never needs a person to clear it.
## The origin is a local repository in this check's own rig.
## Rows: a new path is cloned; a folder holding files and no checkout is replaced by the checkout in one run;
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
rigAssert "a folder holding files and no checkout is pulled over in one run" "$( rigClone "$rigWork/kept" "$rigWork/origin" )" 0
rigAssert "and holds the checkout, not the old files" "$( [ -d "$rigWork/kept/.git" ] && [ ! -e "$rigWork/kept/nested" ] && echo checkout || echo other )" checkout
rigAssert "a failed clone of a new path fails" "$( rigClone "$rigWork/never/made" "$rigWork/no-origin" )" 1
rigAssert "and leaves no folder" "$( [ -e "$rigWork/never/made" ] && echo left || echo none )" none

rigOrigin(){ git -C "$rigWork/origin" -c user.name=rig -c user.email=rig@rig.test "$@" ; }
echo one > "$rigWork/origin/held" && rigOrigin add held && rigOrigin commit -q -m held || rigRefuse "the origin file cannot be made"
rigClone "$rigWork/fresh" "$rigWork/origin" > /dev/null
echo edited > "$rigWork/fresh/held"
rigAssert "an edit with nothing new upstream is pulled over" "$( rigClone "$rigWork/fresh" "$rigWork/origin" ):$( cat "$rigWork/fresh/held" )" 0:one
echo local > "$rigWork/fresh/added"
echo two > "$rigWork/origin/added" && rigOrigin add added && rigOrigin commit -q -m added || rigRefuse "the origin file cannot be added"
rigAssert "an untracked file that upstream adds is pulled over" "$( rigClone "$rigWork/fresh" "$rigWork/origin" ):$( cat "$rigWork/fresh/added" )" 0:two
git -C "$rigWork/fresh" -c user.name=rig -c user.email=rig@rig.test commit -q --allow-empty -m local
rigAssert "a local commit is pulled over" "$( rigClone "$rigWork/fresh" "$rigWork/origin" ):$( git -C "$rigWork/fresh" rev-parse HEAD )" "0:$( rigOrigin rev-parse HEAD )"

[ "$rigFailCount" = 0 ] || { echo "$rigFailCount check(s) failed" ; exit 1 ; }
echo "GIT_CLONE_PULL: OK"
