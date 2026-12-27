# ClonePull ( myx.common git/clonePull )

Clone or pull a read-only checkout. Local edits there are a mistake and are replaced.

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

  --on-conflict-stash

      If fast-forward pull fails, stash local changes (including untracked),
      keep local commits not on origin on a backup branch, fetch, checkout
      target branch and hard-reset to origin/<branch>.

  --on-conflict-discard

      Default. If fast-forward pull fails, or the checkout holds edits,
      untracked files or local commits, discard them, fetch, checkout target
      branch and hard-reset to origin/<branch>. Each discarded file and commit
      is named on standard error.

  --on-conflict-fail

      If fast-forward pull fails, stop with error.

##  Environment:

    MYX_GIT_CLONE_PULL_ON_CONFLICT

      If no --on-conflict-* option is specified, the value of this
      environment variable is used as default conflict policy.

      Supported values: stash, discard, fail.

      If unset, discard is used.

##  Usage notes:

  Use --help to print detailed help for this command.


##  Notes:

  If 'branch' argument is not set, 'master' will be used.
  Use it for read-only checkouts. For a checkout that people edit, use
  'myx.common git/cloneSync', which saves local changes.
  A target folder with no .git is removed, and the repository is cloned in its place.

##  Examples:

	# Clone or synchronize repository content
	`myx.common git/clonePull /tmp/example-repo https://github.com/example/example.git`

	# Clone or synchronize repository content
	`myx.common git/clonePull --no-write /tmp/example-repo https://github.com/example/example.git main`

  # Clone or synchronize and auto-resolve local conflict by stashing changes
  `myx.common git/clonePull --on-conflict-stash /tmp/example-repo https://github.com/example/example.git main`
