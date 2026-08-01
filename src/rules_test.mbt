///|
test "rule catalog includes every category" {
  let rules = built_in_rules()
  inspect(rules.length() >= 30, content="true")
  inspect(find_rule("MC001") is Some(_), content="true")
  inspect(find_rule("MC101") is Some(_), content="true")
  inspect(find_rule("MC301") is Some(_), content="true")
  inspect(find_rule("MC501") is Some(_), content="true")
}

///|
test "find rule by stable id" {
  guard find_rule("variant-added") is Some(info) else { fail("rule missing") }
  inspect(info.code, content="MC401")
  inspect(info.default_severity == Breaking, content="true")
}

///|
test "unknown rule is absent" {
  inspect(find_rule("MC999") is None, content="true")
}

///|
test "rendered rule contains remediation" {
  guard find_rule("MC103") is Some(info) else { fail("rule missing") }
  let rendered = render_rule(info)
  inspect(rendered.contains("Parameter type changed"), content="true")
  inspect(rendered.contains("Remediation:"), content="true")
}
