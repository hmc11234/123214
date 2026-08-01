///|
/// Consumer policy for report filtering and CI failure behavior.
pub(all) struct CompatibilityPolicy {
  minimum_severity : ChangeSeverity
  ignored_rules : Array[String]
  ignored_symbols : Array[String]
  include_informational : Bool
  fail_on_breaking : Bool
  fail_on_feature : Bool
  max_breaking : Int
} derive(Debug, Eq)

///|
pub fn CompatibilityPolicy::strict() -> CompatibilityPolicy {
  {
    minimum_severity: Informational,
    ignored_rules: [],
    ignored_symbols: [],
    include_informational: true,
    fail_on_breaking: true,
    fail_on_feature: false,
    max_breaking: 0,
  }
}

///|
pub fn CompatibilityPolicy::release() -> CompatibilityPolicy {
  {
    minimum_severity: Patch,
    ignored_rules: [],
    ignored_symbols: [],
    include_informational: false,
    fail_on_breaking: true,
    fail_on_feature: false,
    max_breaking: 0,
  }
}

///|
fn symbol_matches(pattern : String, symbol : String) -> Bool {
  if pattern == "*" {
    return true
  }
  let chars : Array[Char] = pattern.iter().collect()
  if chars.length() > 0 && chars[chars.length() - 1] == '*' {
    let prefix = chars_to_string(chars, 0, chars.length() - 1)
    symbol.has_prefix(prefix)
  } else {
    pattern == symbol
  }
}

///|
fn ignored_by_policy(
  change : CompatibilityChange,
  policy : CompatibilityPolicy,
) -> Bool {
  if string_array_contains(policy.ignored_rules, change.rule) {
    return true
  }
  for pattern in policy.ignored_symbols {
    if symbol_matches(pattern, change.symbol) {
      return true
    }
  }
  false
}

///|
/// Filter a report without mutating the original result.
pub fn apply_policy(
  report : CompatibilityReport,
  policy : CompatibilityPolicy,
) -> CompatibilityReport {
  let changes : Array[CompatibilityChange] = []
  for change in report.changes {
    let visible = change.severity.rank() >= policy.minimum_severity.rank() &&
      (policy.include_informational || change.severity != Informational) &&
      !ignored_by_policy(change, policy)
    if visible {
      changes.push(change)
    }
  }
  {
    old_package: report.old_package,
    new_package: report.new_package,
    old_source: report.old_source,
    new_source: report.new_source,
    changes,
    summary: summarize_changes(changes),
    old_diagnostics: report.old_diagnostics,
    new_diagnostics: report.new_diagnostics,
  }
}

///|
/// Decide whether a report should fail a CI job under the supplied policy.
pub fn policy_failed(
  report : CompatibilityReport,
  policy : CompatibilityPolicy,
) -> Bool {
  let filtered = apply_policy(report, policy)
  (policy.fail_on_breaking && filtered.summary.breaking > policy.max_breaking) ||
  (policy.fail_on_feature && filtered.summary.feature > 0)
}
