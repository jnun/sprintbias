# Typing `sprint` instead of `./sprint.sh`

Every command in this guide runs the project's CLI as `./sprint.sh <command>`.
That leading `./` gets old fast. This guide shows how to type just
`sprint <command>` instead.

## The one-line fix: an alias

Add this line to your shell's startup file:

```bash
alias sprint='./sprint.sh'
```

- **zsh** (the macOS default) → `~/.zshrc`
- **bash** → `~/.bashrc` (or `~/.bash_profile`)

Then reload your shell:

```bash
source ~/.zshrc     # or: source ~/.bashrc
```

Now, from a project root, `sprint chat 214` runs `./sprint.sh chat 214`.

Global provider flags still work the same way — they sit before the command:

```bash
sprint -g work          # Grok Build this run
sprint -c chat 214      # Claude Code this run
```

`setup.sh` offers to add this alias at the end of a fresh install.

## Why the alias is relative

Each project carries its own `sprint.sh` at its own version. A relative alias
runs the copy in the project you are standing in, so one alias works across all
your projects. It works from a project's root directory, where `sprint.sh`
lives.

## Bonus: make it work from any subdirectory

If you often work deep inside a project and want `sprint` to work from
subfolders too, use a small shell **function** instead of the alias. It walks up
from your current directory to find the nearest `sprint.sh` and runs that one:

```bash
# add to ~/.zshrc or ~/.bashrc instead of the alias
sprint() {
  local d="$PWD"
  while [ "$d" != / ]; do
    if [ -x "$d/sprint.sh" ]; then
      ( cd "$d" && ./sprint.sh "$@" )
      return
    fi
    d="$(dirname "$d")"
  done
  echo "SprintBias not found from $PWD" >&2
  return 1
}
```

It still runs each project's own copy; it just finds the project root for you.

The shortcut is optional: `./sprint.sh` always works.
