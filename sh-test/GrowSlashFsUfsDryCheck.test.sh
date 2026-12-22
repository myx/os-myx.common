#!/bin/sh
## Offline check of os/growSlashFsUfs: the command changes a disk only when told to.
## Every disk tool is a stub in this check's own rig, each logging its call to one file.
## Rows: no flag prints the help on stderr and exits 1, running nothing; selectors without a flag do the same;
## --execute and --yes run the sequence; selectors after --execute reach the tools; --help runs nothing.
## Run as `sh GrowSlashFsUfsDryCheck.test.sh`. RIG_GROW_UFS_PKG names another package tree to read.
set -u
rigPkg="${RIG_GROW_UFS_PKG:-$( cd "$( dirname "$0" )/.." && pwd )}"
rigTarball="$rigPkg/host/tarball"
rigShare="$rigTarball/share/myx.common"
rigCommand="$rigShare/bin/os/growSlashFsUfs.FreeBSD"
rigRefuse(){ echo "⛔ ERROR: $1 -- refusing to report a result" >&2 ; exit 1 ; }
[ "$( uname -s )" = FreeBSD ] || rigRefuse "os/growSlashFsUfs is a FreeBSD command"
[ -f "$rigCommand" ] || rigRefuse "no command at $rigCommand"
[ -f "$rigTarball/bin/myx.common" ] || rigRefuse "no dispatcher at $rigTarball/bin/myx.common"
sh -n "$rigCommand" || rigRefuse "the command does not parse"

rigWork="$( mktemp -d "$rigPkg/sh-test/.rig-grow-ufs.XXXXXX" )" || exit 1
trap 'rm -rf -- "$rigWork"' EXIT
rigBin="$rigWork/bin"
rigLog="$rigWork/stub-calls.log"
rigOut="$rigWork/stdout"
rigErr="$rigWork/stderr"
mkdir -p "$rigBin" || exit 1

for rigName in growfs swapoff swapon service sysctl camcontrol devctl ; do
	printf '#!/bin/sh\nprintf "%%s %%s\\n" "%s" "$*" >> "%s"\nexit 0\n' "$rigName" "$rigLog" > "$rigBin/$rigName"
	chmod +x "$rigBin/$rigName"
done

## gpart and geom answer as a FreeBSD disk with one UFS slice and one swap partition:
## da0 for auto-detection, ada0 for the manual disk selectors.
cat > "$rigBin/gpart" <<EOF
#!/bin/sh
printf 'gpart %s\n' "\$*" >> "$rigLog"
case "\$*" in
	show*)
		printf '%s\n' \\
			'         40    62910520     1  freebsd-boot  (512K)' \\
			'       1064    60000000     2  freebsd-ufs  (29G)' \\
			'   60001064     2000000     3  freebsd-swap  (1.0G)' \\
			'   62001064      900000     -  free -  (1.4G)'
	;;
	status*) echo 'present' ;;
esac
exit 0
EOF
chmod +x "$rigBin/gpart"

cat > "$rigBin/geom" <<EOF
#!/bin/sh
printf 'geom %s\n' "\$*" >> "$rigLog"
case "\$*" in
	'disk status -s da0'|'disk status -s ada0') echo 'da0 1' ;;
esac
exit 0
EOF
chmod +x "$rigBin/geom"

rigPass=0 ; rigFail=0
rigCheck(){ ## what, actual, expected
	if [ "$2" = "$3" ] ; then
		rigPass=$(( rigPass + 1 ))
		printf '  PASS  %s\n' "$1"
	else
		rigFail=$(( rigFail + 1 ))
		printf '  FAIL  %s\n        expected: %s\n        actual:   %s\n' "$1" "$3" "$2"
	fi
}
rigRun(){ ## the command's own arguments
	rm -f "$rigLog"
	PATH="$rigBin:$rigTarball/bin:/usr/bin:/bin" MYXROOT="$rigShare" myx.common os/growSlashFsUfs "$@" > "$rigOut" 2> "$rigErr"
	rigRc=$?
}
rigLogged(){ ## pattern -- yes when a stub logged a matching call
	[ -f "$rigLog" ] && grep -q -- "$1" "$rigLog" && echo yes || echo no
}
rigCount(){ ## pattern -- how many stub calls match
	if [ -f "$rigLog" ] ; then grep -c -- "$1" "$rigLog" || : ; else echo 0 ; fi
}

echo '-- 1. no flag --'
rigRun
rigCheck "exit status is 1" "$rigRc" "1"
rigCheck "no stub was called" "$( rigCount '^' )" "0"
rigCheck "stdout stays empty" "$( wc -c < "$rigOut" | tr -d ' ' )" "0"
rigCheck "stderr names the --execute syntax" "$( grep -c 'Syntax: myx.common os/growSlashFsUfs --execute' "$rigErr" || : )" "1"

echo '-- 2. disk selectors without a flag --'
rigRun ada0 ada0s1 2 3
rigCheck "exit status is 1" "$rigRc" "1"
rigCheck "no stub was called" "$( rigCount '^' )" "0"

echo '-- 3. --execute, auto-detected disk --'
rigRun --execute
rigCheck "exit status is 0" "$rigRc" "0"
rigCheck "gpart was called" "$( rigLogged '^gpart ' )" "yes"
rigCheck "service ran growfs" "$( rigLogged '^service growfs onestart' )" "yes"
rigCheck "sysctl was called" "$( rigLogged '^sysctl ' )" "yes"
rigCheck "swapoff was called" "$( rigLogged '^swapoff -a' )" "yes"
rigCheck "swapon was called" "$( rigLogged '^swapon -a' )" "yes"

echo '-- 4. --execute with disk selectors --'
rigRun --execute ada0 ada0s1 2 3
rigCheck "exit status is 0" "$rigRc" "0"
rigCheck "the disk selector reaches geom" "$( rigLogged '^geom disk status -s ada0' )" "yes"
rigCheck "the partition selector reaches gpart" "$( rigLogged '^gpart show ada0s1' )" "yes"
rigCheck "the swap index reaches gpart delete" "$( rigLogged '^gpart delete -i 3 ada0s1' )" "yes"

echo '-- 5. --yes --'
rigRun --yes
rigCheck "exit status is 0" "$rigRc" "0"
rigCheck "gpart was called" "$( rigLogged '^gpart ' )" "yes"

echo '-- 6. --help --'
rigRun --help
rigCheck "exit status is 1" "$rigRc" "1"
rigCheck "no stub was called" "$( rigCount '^' )" "0"
rigCheck "stderr carries the manual" "$( grep -c 'GrowSlashFsUfs ( myx.common os/growSlashFsUfs )' "$rigErr" || : )" "1"

if [ "$rigFail" -ne 0 ] ; then
	echo "⛔ GROW UFS CHECK FAILED: $rigFail of $(( rigPass + rigFail ))" >&2
	exit 1
fi
printf 'GROW_UFS_DRY: OK (%d assertions, offline)\n' "$rigPass"
