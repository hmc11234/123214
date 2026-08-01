///|
fn sample_report() -> CompatibilityReport {
  compare_text(
    "package \"demo\"\npub fn parse(String) -> Int\n",
    "package \"demo\"\npub fn parse(Bytes) -> Int\npub fn format(Int) -> String\n",
    old_name="v1/api.mbti",
    new_name="v2/api.mbti",
  )
}

///|
test "json report includes schema and summary" {
  let output = render_json(sample_report())
  inspect(output.contains("\"schemaVersion\":\"1.0\""), content="true")
  inspect(output.contains("\"breaking\":1"), content="true")
  inspect(output.contains("\"feature\":1"), content="true")
  inspect(output.contains("\"suggestedBump\":\"major\""), content="true")
}

///|
test "compact json has no formatting newlines" {
  let output = render_json(sample_report(), pretty=false)
  inspect(output.contains("\n"), content="false")
  inspect(output.has_prefix("{"), content="true")
  inspect(output.has_suffix("}"), content="true")
}

///|
test "json report escapes special characters" {
  let report = compare_text(
    "pub fn quoted(name : String) -> Int\n", "pub fn quoted(renamed : String) -> Int\n",
  )
  let output = render_json(report)
  inspect(output.contains("parameter 'name' label changed"), content="true")
}

///|
test "markdown report contains summary table" {
  let output = render_markdown(sample_report())
  inspect(output.contains("# MoonCompat API Report"), content="true")
  inspect(
    output.contains("| Impact | Rule | Symbol | Description |"),
    content="true",
  )
  inspect(output.contains("MC103"), content="true")
}

///|
test "markdown report includes signature details" {
  let output = render_markdown(sample_report())
  inspect(output.contains("<details>"), content="true")
  inspect(output.contains("```diff"), content="true")
  inspect(output.contains("- pub fn parse(String) -> Int"), content="true")
}

///|
test "empty markdown report says no changes" {
  let output = render_markdown(compare_text("", ""))
  inspect(output.contains("No public API changes detected."), content="true")
}

///|
test "terminal report lists impacts" {
  let output = render_terminal(sample_report())
  inspect(output.contains("[BREAK] MC103 parse"), content="true")
  inspect(output.contains("[ADD] MC003 format"), content="true")
  inspect(output.contains("Suggested bump: major"), content="true")
}

///|
test "colored terminal report emits ansi escapes" {
  let output = render_terminal(sample_report(), color=true)
  inspect(output.contains("\u{001b}[31m"), content="true")
}

///|
test "sarif report includes standard version" {
  let output = render_sarif(sample_report())
  inspect(output.contains("\"version\":\"2.1.0\""), content="true")
  inspect(output.contains("\"name\":\"MoonCompat\""), content="true")
}

///|
test "sarif maps breaking change to error" {
  let output = render_sarif(sample_report())
  inspect(output.contains("\"level\":\"error\""), content="true")
  inspect(output.contains("\"ruleId\":\"MC103\""), content="true")
}

///|
test "sarif carries source path and line" {
  let output = render_sarif(sample_report())
  inspect(output.contains("v2/api.mbti"), content="true")
  inspect(output.contains("\"startLine\":2"), content="true")
}
