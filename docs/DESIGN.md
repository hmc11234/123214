# MoonCompat design

## Pipeline

MoonCompat deliberately separates syntax recovery from compatibility policy:

1. `lex` converts source into tokens with line/column spans.
2. `parse_interface` creates a formatting-independent public API model.
3. `compare_interfaces` matches stable symbols and emits atomic changes.
4. `apply_policy` filters acknowledged changes for one consumer or release.
5. A renderer converts the same report into terminal, JSON, Markdown or SARIF.

This separation makes parser behavior testable without release policy and keeps
machine-readable output consistent with the terminal report.

## Identity and normalization

Top-level declarations are matched by their public name. Methods use
`Owner::name`. Formatting, comments and insignificant whitespace do not affect
the normalized signature. Documentation is retained separately so projects can
choose whether documentation-only changes appear in reports.

## Conservative rules

Source compatibility is evaluated from the downstream user's perspective.
Enum additions, required `pub(all)` struct fields and required trait methods are
breaking even though they add functionality, because existing exhaustive
matches, struct literals or implementations may stop compiling.

## Recovery

`.mbti` evolves with MoonBit. Unknown declarations generate diagnostics and the
parser resumes at the next line. Recognized public declarations are still
compared, allowing a report to explain incomplete coverage instead of crashing.

## Portability

All semantic code lives in `src` and uses portable MoonBit. Filesystem and
process access live only in the JS-targeted CLI package. Other hosts can embed
the library and supply interface strings directly.
