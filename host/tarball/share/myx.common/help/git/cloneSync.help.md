# CloneSync ( myx.common git/cloneSync )

Synchronize an editable checkout with optional push. Local changes are saved, never discarded.

Supported OS: Linux, FreeBSD, Darwin.

##  Arguments:

  <dst_path>

      Destination path.

  <repo_url>

      Repository URL.

  <branch>

      Branch name.

##  Options:

  --no-write

      Option supported by this command.

  --no-push

      Option supported by this command.

##  Usage notes:

  Use --help to print detailed help for this command.


##  Notes:

  If 'branch' argument is not set, 'master' will be used as default.
  '--no-push' implies '--no-write' and skips every push. It still merges and never discards local changes,
  so it is not 'myx.common git/clonePull', which replaces local edits.

##  Examples:

	# Clone or synchronize repository content
	`myx.common git/cloneSync /tmp/example-repo https://github.com/example/example.git`

	# Clone or synchronize repository content
	`myx.common git/cloneSync --no-write /tmp/example-repo https://github.com/example/example.git main`

	# Clone or synchronize repository content
	`myx.common git/cloneSync --no-push /tmp/example-repo https://github.com/example/example.git main`
