///|
test "strict policy fails on breaking change" {
  let report = compare_text("pub fn old() -> Unit\n", "")
  inspect(policy_failed(report, CompatibilityPolicy::strict()), content="true")
}

///|
test "strict policy accepts compatible feature" {
  let report = compare_text("", "pub fn added() -> Unit\n")
  inspect(policy_failed(report, CompatibilityPolicy::strict()), content="false")
}

///|
test "policy can fail on features" {
  let report = compare_text("", "pub fn added() -> Unit\n")
  let policy = CompatibilityPolicy::strict()
  let feature_policy = { ..policy, fail_on_feature: true }
  inspect(policy_failed(report, feature_policy), content="true")
}

///|
test "policy can allow a breaking budget" {
  let report = compare_text(
    "pub fn one() -> Unit\npub fn two() -> Unit\n", "pub fn one() -> Unit\n",
  )
  let policy = { ..CompatibilityPolicy::strict(), max_breaking: 1 }
  inspect(policy_failed(report, policy), content="false")
}

///|
test "policy can ignore a rule" {
  let report = compare_text("pub fn removed() -> Unit\n", "")
  let policy = {
    ..CompatibilityPolicy::strict(),
    ignored_rules: ["api-removed"],
  }
  let filtered = apply_policy(report, policy)
  inspect(filtered.changes.length(), content="0")
  inspect(policy_failed(report, policy), content="false")
}

///|
test "policy can ignore exact symbol" {
  let report = compare_text(
    "pub fn keep() -> Unit\npub fn legacy() -> Unit\n", "pub fn keep() -> Unit\n",
  )
  let policy = { ..CompatibilityPolicy::strict(), ignored_symbols: ["legacy"] }
  inspect(apply_policy(report, policy).changes.length(), content="0")
}

///|
test "policy supports symbol prefix wildcard" {
  let report = compare_text("pub fn Internal::old(Self) -> Unit\n", "")
  let policy = {
    ..CompatibilityPolicy::strict(),
    ignored_symbols: ["Internal::*"],
  }
  inspect(apply_policy(report, policy).changes.length(), content="0")
}

///|
test "release policy removes information" {
  let report = compare_text(
    "/// old\npub fn run() -> Unit\n", "/// new\npub fn run() -> Unit\n",
  )
  let filtered = apply_policy(report, CompatibilityPolicy::release())
  inspect(filtered.changes.length(), content="0")
}

///|
test "filter recomputes summary" {
  let report = compare_text(
    "pub fn removed() -> Unit\n", "pub fn added() -> Unit\n",
  )
  let policy = {
    ..CompatibilityPolicy::strict(),
    ignored_rules: ["api-removed"],
  }
  let filtered = apply_policy(report, policy)
  inspect(filtered.summary.breaking, content="0")
  inspect(filtered.summary.feature, content="1")
  inspect(filtered.summary.suggested_bump == Minor, content="true")
}
