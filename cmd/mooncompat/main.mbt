///|
/// Node.js host bindings are deliberately isolated to the CLI package. The
/// reusable parser and compatibility engine remain portable MoonBit code.
#module("node:fs")
extern "js" fn read_file(path : String, encoding : String) -> String = "readFileSync"

///|
#module("node:fs")
extern "js" fn write_file(
  path : String,
  content : String,
  encoding : String,
) -> Unit = "writeFileSync"

///|
extern "js" fn process_arguments() -> Array[String] = "() => process.argv.slice(2)"

///|
extern "js" fn set_exit_code(code : Int) -> Unit = "(code) => { process.exitCode = code }"

///|
extern "js" fn stderr(message : String) -> Unit = "(message) => console.error(message)"

///|
struct CliOptions {
  mut command : String
  mut old_path : String
  mut new_path : String
  mut format : String
  mut output : String
  mut current_version : String
  mut color : Bool
  mut fail_on_breaking : Bool
  mut fail_on_feature : Bool
  ignored_rules : Array[String]
  ignored_symbols : Array[String]
  mut include_info : Bool
  mut show_help : Bool
  mut show_version : Bool
  errors : Array[String]
}

///|
fn CliOptions::new() -> CliOptions {
  {
    command: "compare",
    old_path: "",
    new_path: "",
    format: "terminal",
    output: "",
    current_version: "",
    color: false,
    fail_on_breaking: true,
    fail_on_feature: false,
    ignored_rules: [],
    ignored_symbols: [],
    include_info: true,
    show_help: false,
    show_version: false,
    errors: [],
  }
}

///|
fn usage() -> String {
  (
    #|MoonCompat 0.1.0 - MoonBit public API compatibility checker
    #|
    #|USAGE
    #|  mooncompat compare <OLD.mbti> <NEW.mbti> [OPTIONS]
    #|  mooncompat explain <RULE>
    #|  mooncompat rules
    #|
    #|OPTIONS
    #|  -f, --format <terminal|json|markdown|sarif>
    #|  -o, --output <FILE>              Write the report to a file
    #|      --current-version <VERSION>  Print the recommended next version
    #|      --color                      Enable ANSI terminal colors
    #|      --fail-on <breaking|feature|none>
    #|      --ignore-rule <RULE-ID>      Ignore one stable rule identifier
    #|      --ignore-symbol <PATTERN>    Ignore a symbol; suffix '*' is supported
    #|      --no-info                    Hide informational changes
    #|  -h, --help                       Show this help
    #|  -V, --version                    Show the version
    #|
    #|EXAMPLES
    #|  mooncompat compare baseline.mbti current.mbti
    #|  mooncompat compare v1.mbti v2.mbti --format markdown --output api-report.md
    #|  mooncompat compare v1.mbti v2.mbti --format sarif --output mooncompat.sarif
    #|  mooncompat explain MC401
  )
}

///|
fn take_value(
  args : Array[String],
  index : Int,
  option : String,
  errors : Array[String],
) -> String? {
  if index + 1 >= args.length() {
    errors.push("missing value for " + option)
    None
  } else {
    Some(args[index + 1])
  }
}

///|
fn valid_format(format : String) -> Bool {
  format == "terminal" ||
  format == "json" ||
  format == "markdown" ||
  format == "sarif"
}

///|
fn parse_arguments(args : Array[String]) -> CliOptions {
  let options = CliOptions::new()
  let positional : Array[String] = []
  let mut i = 0
  if args.length() > 0 &&
    (
      args[0] == "compare" ||
      args[0] == "check" ||
      args[0] == "explain" ||
      args[0] == "rules"
    ) {
    options.command = args[0]
    i = 1
  }
  while i < args.length() {
    let argument = args[i]
    match argument {
      "-h" | "--help" => options.show_help = true
      "-V" | "--version" => options.show_version = true
      "--color" => options.color = true
      "--no-info" => options.include_info = false
      "-f" | "--format" =>
        match take_value(args, i, argument, options.errors) {
          Some(value) => {
            options.format = value
            i = i + 1
          }
          None => ()
        }
      "-o" | "--output" =>
        match take_value(args, i, argument, options.errors) {
          Some(value) => {
            options.output = value
            i = i + 1
          }
          None => ()
        }
      "--current-version" =>
        match take_value(args, i, argument, options.errors) {
          Some(value) => {
            options.current_version = value
            i = i + 1
          }
          None => ()
        }
      "--ignore-rule" =>
        match take_value(args, i, argument, options.errors) {
          Some(value) => {
            options.ignored_rules.push(value)
            i = i + 1
          }
          None => ()
        }
      "--ignore-symbol" =>
        match take_value(args, i, argument, options.errors) {
          Some(value) => {
            options.ignored_symbols.push(value)
            i = i + 1
          }
          None => ()
        }
      "--fail-on" =>
        match take_value(args, i, argument, options.errors) {
          Some("breaking") => {
            options.fail_on_breaking = true
            options.fail_on_feature = false
            i = i + 1
          }
          Some("feature") => {
            options.fail_on_breaking = true
            options.fail_on_feature = true
            i = i + 1
          }
          Some("none") => {
            options.fail_on_breaking = false
            options.fail_on_feature = false
            i = i + 1
          }
          Some(value) => {
            options.errors.push("invalid --fail-on value: " + value)
            i = i + 1
          }
          None => ()
        }
      _ =>
        if argument.has_prefix("-") {
          options.errors.push("unknown option: " + argument)
        } else {
          positional.push(argument)
        }
    }
    i = i + 1
  }
  if options.command == "explain" {
    if positional.length() == 1 {
      options.old_path = positional[0]
    } else if !options.show_help && !options.show_version {
      options.errors.push("explain requires exactly one rule code or id")
    }
  } else if options.command == "rules" {
    if positional.length() > 0 {
      options.errors.push("rules does not accept positional arguments")
    }
  } else if positional.length() == 2 {
    options.old_path = positional[0]
    options.new_path = positional[1]
  } else if !options.show_help && !options.show_version {
    options.errors.push("compare requires OLD.mbti and NEW.mbti")
  }
  if !valid_format(options.format) {
    options.errors.push("unsupported report format: " + options.format)
  }
  options
}

///|
fn render_by_format(
  report : @compat.CompatibilityReport,
  options : CliOptions,
) -> String {
  match options.format {
    "json" => @compat.render_json(report)
    "markdown" => @compat.render_markdown(report)
    "sarif" => @compat.render_sarif(report)
    _ => @compat.render_terminal(report, color=options.color)
  }
}

///|
fn run_explain(query : String) -> Unit {
  match @compat.find_rule(query) {
    Some(info) => println(@compat.render_rule(info))
    None => {
      stderr("unknown MoonCompat rule: " + query)
      set_exit_code(2)
    }
  }
}

///|
fn run_rule_list() -> Unit {
  for info in @compat.built_in_rules() {
    println(
      "\{info.code}\t\{info.id}\t\{info.default_severity.label()}\t\{info.title}",
    )
  }
}

///|
fn run_compare(options : CliOptions) -> Unit {
  let old_source = read_file(options.old_path, "utf8")
  let new_source = read_file(options.new_path, "utf8")
  let unfiltered = @compat.compare_text(
    old_source,
    new_source,
    old_name=options.old_path,
    new_name=options.new_path,
  )
  let base_policy = @compat.CompatibilityPolicy::strict()
  let policy = {
    ..base_policy,
    ignored_rules: options.ignored_rules,
    ignored_symbols: options.ignored_symbols,
    include_informational: options.include_info,
    fail_on_breaking: options.fail_on_breaking,
    fail_on_feature: options.fail_on_feature,
  }
  let report = @compat.apply_policy(unfiltered, policy)
  let output = render_by_format(report, options)
  if options.output == "" {
    println(output)
  } else {
    write_file(options.output, output, "utf8")
    println("MoonCompat report written to " + options.output)
  }
  if options.current_version != "" {
    match @compat.recommend_version(options.current_version, report) {
      Some(version) => println("Recommended next version: " + version)
      None => {
        stderr("invalid semantic version: " + options.current_version)
        set_exit_code(2)
        return
      }
    }
  }
  if @compat.policy_failed(unfiltered, policy) {
    set_exit_code(1)
  }
}

///|
fn main {
  let options = parse_arguments(process_arguments())
  if options.show_version {
    println("mooncompat 0.1.0")
    return
  }
  if options.show_help {
    println(usage())
    return
  }
  if options.errors.length() > 0 {
    for error in options.errors {
      stderr("error: " + error)
    }
    stderr("\n" + usage())
    set_exit_code(2)
    return
  }
  match options.command {
    "explain" => run_explain(options.old_path)
    "rules" => run_rule_list()
    _ => run_compare(options)
  }
}
