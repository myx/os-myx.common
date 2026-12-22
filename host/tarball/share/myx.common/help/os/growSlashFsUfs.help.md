# GrowSlashFsUfs ( myx.common os/growSlashFsUfs )

Grow FreeBSD UFS root filesystem to consume additional disk space.

Supported OS: FreeBSD.

Encapsulates gpart + growfs sequence required after disk expansion.

##  Arguments:

  <disk-name> <slice-name> [<ufs-partition-index> [<swap-partition-index>]]

      Manual device selectors, given after the --yes or --execute flag, when auto values are not desired.

##  Options:

  --yes, --execute

      Grow the filesystem now. Must be the first argument.

Without --yes or --execute as the first argument the command prints its syntax to stderr and exits 1. Nothing runs and no disk is touched.

##  Requirements:

  Root privileges.

##  Examples:

	# Grow FreeBSD UFS root filesystem to consume additional disk space
	`myx.common os/growSlashFsUfs --execute`

	# Grow FreeBSD UFS root filesystem on the named disk and partition
	`myx.common os/growSlashFsUfs --execute ada0 ada0s1 2 3`

	# Print the help and exit 1, changing nothing
	`myx.common os/growSlashFsUfs`
