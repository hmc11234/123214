///|
fn json_escape(text : String) -> String {
  let builder = StringBuilder(size_hint=text.length() + 8)
  for ch in text.iter() {
    match ch {
      '"' => builder.write_string("\\\"")
      '\\' => builder.write_string("\\\\")
      '\n' => builder.write_string("\\n")
      '\r' => builder.write_string("\\r")
      '\t' => builder.write_string("\\t")
      '\u{08}' => builder.write_string("\\b")
      '\u{0c}' => builder.write_string("\\f")
      _ => builder.write_char(ch)
    }
  }
  builder.to_string()
}

///|
fn json_string(text : String) -> String {
  "\"" + json_escape(text) + "\""
}

///|
fn json_optional(value : String?) -> String {
  match value {
    Some(text) => json_string(text)
    None => "null"
  }
}

///|
fn render_json_change(change : CompatibilityChange, pretty : Bool) -> String {
  let separator = if pretty { ",\n      " } else { "," }
  let prefix = if pretty { "{\n      " } else { "{" }
  let suffix = if pretty { "\n    }" } else { "}" }
  let fields = [
    "\"severity\":" + json_string(change.severity.label()),
    "\"code\":" + json_string(change.kind.code()),
    "\"kind\":" + json_string(change.rule),
    "\"symbol\":" + json_string(change.symbol),
    "\"message\":" + json_string(change.message),
    "\"oldSignature\":" + json_optional(change.old_signature),
    "\"newSignature\":" + json_optional(change.new_signature),
  ]
  prefix + fields.join(separator) + suffix
}

///|
/// Render a stable machine-readable JSON report without a runtime dependency.
pub fn render_json(
  report : CompatibilityReport,
  pretty? : Bool = true,
) -> String {
  let builder = StringBuilder()
  let newline = if pretty { "\n" } else { "" }
  let indent = if pretty { "  " } else { "" }
  let separator = if pretty { ",\n" } else { "," }
  builder.write_string("{" + newline)
  let header = [
    indent + "\"schemaVersion\":\"1.0\"",
    indent + "\"oldPackage\":" + json_string(report.old_package),
    indent + "\"newPackage\":" + json_string(report.new_package),
    indent + "\"oldSource\":" + json_string(report.old_source),
    indent + "\"newSource\":" + json_string(report.new_source),
  ]
  builder.write_string(header.join(separator))
  builder.write_string(separator)
  builder.write_string(indent + "\"summary\":{")
  if pretty {
    builder.write_string("\n")
  }
  let inner = if pretty { "    " } else { "" }
  let summary = [
    inner + "\"breaking\":\{report.summary.breaking}",
    inner + "\"feature\":\{report.summary.feature}",
    inner + "\"patch\":\{report.summary.patch}",
    inner + "\"informational\":\{report.summary.informational}",
    inner +
    "\"suggestedBump\":" +
    json_string(report.summary.suggested_bump.label()),
  ]
  builder.write_string(summary.join(separator))
  if pretty {
    builder.write_string("\n" + indent)
  }
  builder.write_string("}")
  builder.write_string(separator)
  builder.write_string(indent + "\"changes\":[")
  if report.changes.length() > 0 && pretty {
    builder.write_string("\n    ")
  }
  let rendered : Array[String] = []
  for change in report.changes {
    rendered.push(render_json_change(change, pretty))
  }
  builder.write_string(rendered.join(if pretty { ",\n    " } else { "," }))
  if report.changes.length() > 0 && pretty {
    builder.write_string("\n" + indent)
  }
  builder.write_string("]" + newline + "}")
  builder.to_string()
}

///|
fn markdown_escape(text : String) -> String {
  text.replace_all(old="|", new="\\|").replace_all(old="\n", new=" ")
}

///|
fn severity_icon(severity : ChangeSeverity) -> String {
  match severity {
    Breaking => "🔴"
    Feature => "🟢"
    Patch => "🟡"
    Informational => "🔵"
  }
}

///|
/// Render a review-friendly Markdown report suitable for a pull request.
pub fn render_markdown(report : CompatibilityReport) -> String {
  let builder = StringBuilder()
  builder.write_string("# MoonCompat API Report\n\n")
  builder.write_string(
    "Comparing `\{report.old_source}` with `\{report.new_source}`.\n\n",
  )
  builder.write_string("## Summary\n\n")
  builder.write_string("- Breaking changes: **\{report.summary.breaking}**\n")
  builder.write_string("- Compatible features: **\{report.summary.feature}**\n")
  builder.write_string("- Patch changes: **\{report.summary.patch}**\n")
  builder.write_string(
    "- Informational changes: **\{report.summary.informational}**\n",
  )
  builder.write_string(
    "- Suggested version bump: **\{report.summary.suggested_bump.label()}**\n\n",
  )
  if report.changes.length() == 0 {
    builder.write_string("No public API changes detected.\n")
    return builder.to_string()
  }
  builder.write_string("## Changes\n\n")
  builder.write_string("| Impact | Rule | Symbol | Description |\n")
  builder.write_string("| --- | --- | --- | --- |\n")
  for change in report.changes {
    builder.write_string(
      "| \{severity_icon(change.severity)} \{change.severity.label()} " +
      "| `\{change.kind.code()}` " +
      "| `\{markdown_escape(change.symbol)}` " +
      "| \{markdown_escape(change.message)} |\n",
    )
  }
  builder.write_string("\n")
  for change in report.changes {
    if change.old_signature is Some(_) || change.new_signature is Some(_) {
      builder.write_string(
        "<details>\n<summary>`\{change.symbol}` signatures</summary>\n\n",
      )
      builder.write_string("```diff\n")
      match change.old_signature {
        Some(signature) => builder.write_string("- " + signature + "\n")
        None => ()
      }
      match change.new_signature {
        Some(signature) => builder.write_string("+ " + signature + "\n")
        None => ()
      }
      builder.write_string("```\n\n</details>\n\n")
    }
  }
  builder.to_string()
}

///|
/// Render a concise terminal report with no ANSI dependency.
pub fn render_terminal(
  report : CompatibilityReport,
  color? : Bool = false,
) -> String {
  let builder = StringBuilder()
  builder.write_string(
    "MoonCompat: \{report.old_source} -> \{report.new_source}\n",
  )
  builder.write_string(
    "Result: \{report.summary.breaking} breaking, " +
    "\{report.summary.feature} feature, " +
    "\{report.summary.patch} patch, " +
    "\{report.summary.informational} info\n",
  )
  builder.write_string(
    "Suggested bump: \{report.summary.suggested_bump.label()}\n",
  )
  for change in report.changes {
    let prefix = match change.severity {
      Breaking => if color { "\u{001b}[31mBREAK\u{001b}[0m" } else { "BREAK" }
      Feature => if color { "\u{001b}[32mADD\u{001b}[0m" } else { "ADD" }
      Patch => if color { "\u{001b}[33mPATCH\u{001b}[0m" } else { "PATCH" }
      Informational =>
        if color {
          "\u{001b}[34mINFO\u{001b}[0m"
        } else {
          "INFO"
        }
    }
    builder.write_string(
      "[\{prefix}] \{change.kind.code()} \{change.symbol}: \{change.message}\n",
    )
  }
  builder.to_string()
}

///|
/// Render a minimal SARIF 2.1.0 document for code-scanning ingestion.
pub fn render_sarif(report : CompatibilityReport) -> String {
  let builder = StringBuilder()
  builder.write_string(
    (
      #|{"version":"2.1.0","$schema":"https://json.schemastore.org/sarif-2.1.0.json","runs":[{"tool":{"driver":{"name":"MoonCompat","version":"0.1.0"}},"results":[
    ),
  )
  let results : Array[String] = []
  for change in report.changes {
    let level = match change.severity {
      Breaking => "error"
      Feature | Patch => "warning"
      Informational => "note"
    }
    let line = match change.new_span {
      Some(span) => span.line
      None =>
        match change.old_span {
          Some(span) => span.line
          None => 1
        }
    }
    let uri = if change.new_span is Some(_) {
      report.new_source
    } else {
      report.old_source
    }
    results.push(
      "{\"ruleId\":" +
      json_string(change.kind.code()) +
      ",\"level\":" +
      json_string(level) +
      ",\"message\":{\"text\":" +
      json_string(change.message) +
      "}" +
      ",\"locations\":[{\"physicalLocation\":{\"artifactLocation\":{\"uri\":" +
      json_string(uri) +
      "},\"region\":{\"startLine\":\{line}}}}]}",
    )
  }
  builder.write_string(results.join(","))
  builder.write_string("]}]}")
  builder.to_string()
}
