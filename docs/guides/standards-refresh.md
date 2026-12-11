# Standards Refresh

How the maintainer keeps the standards library in `docs/sprintbias/standards/`
current. Published practice moves and new incidents teach new rules; a standard
is worth copying only while it is current. Precedence between published
practice and field decisions lives in [_index.md](../sprintbias/standards/_index.md);
the routine follows it.

## When

The refresh is due before a release once any standard's `Updated:` date is more
than 90 days old. This prints the oldest date:

```bash
grep -rh '^Updated:' docs/sprintbias/standards | sort | head -1 | cut -d' ' -f2
```

## Routine

Step	Do
Fetch	Open each URL under a file's ## Sources and read the current published text.
Mark	A source you fetched gets checked with today's date. One you could not fetch keeps cited with its old date.
Rewrite	A rule whose source changed gets rewritten to match it, Why line included.
Add		News with a published source (an advisory, a new RFC, a framework release) becomes a new rule, its source added under ## Sources.
Retire	A rule its source withdrew is deleted, with its source line.
Date	Set the file's Updated: line to today when any rule or source line changed.
Check	Run bash docs/tests/test-standards.sh until it passes.
Log		One bullet under ## Unreleased in CHANGELOG.md names the layers that changed.

## Parallel

Each layer folder is its own unit of work. Run one agent per layer, each
fetching only its own sources; `_cross-cutting` is one more layer. Every agent
edits only its folder, so the runs never share a file.

## Shape

Each edit keeps the form in `_index.md` ## Shape: the Updated: line under the
scope line, one bullet per rule with its Why, and ## Sources last with one
dated source per line, published sources first.
