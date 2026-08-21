///|
test "lexer recognizes package and public function" {
  let (tokens, diagnostics) = lex(
    (
      #|package "demo/lib"
      #|pub fn add(Int, Int) -> Int
      #|
    ),
  )
  inspect(diagnostics.length(), content="0")
  debug_inspect(tokens[0].kind, content="KeywordPackage")
  debug_inspect(tokens[1].kind, content="StringLiteral")
  debug_inspect(tokens[3].kind, content="KeywordPub")
  debug_inspect(tokens[4].kind, content="KeywordFn")
  inspect(tokens[5].text, content="add")
}

///|
test "lexer preserves documentation comments" {
  let (tokens, _) = lex("/// Adds two values.\npub fn add(Int, Int) -> Int\n")
  debug_inspect(tokens[0].kind, content="DocComment")
  inspect(tokens[0].text, content="/// Adds two values.")
  debug_inspect(tokens[1].kind, content="Newline")
}

///|
test "lexer recognizes visibility modifiers" {
  let (tokens, _) = lex("pub(open) trait Reader {}\npub(all) struct Item {}")
  let kinds = tokens.map(token => token.kind)
  inspect(
    kinds.length() >= 6 &&
    kinds[0] == KeywordPub &&
    kinds[1] == LeftParen &&
    kinds[2] == KeywordOpen &&
    kinds[3] == RightParen &&
    kinds[4] == KeywordTrait &&
    kinds[5] == Identifier,
    content="true",
  )
}

///|
test "lexer recognizes arrows and error marker" {
  let (tokens, _) = lex("fn load(String) -> Bytes raise IOError")
  let labels = tokens.map(token => token.kind.label())
  inspect(labels.contains("->"), content="true")
  inspect(labels.contains("raise"), content="true")
}

///|
test "lexer supports unicode identifiers" {
  let (tokens, diagnostics) = lex("pub fn 计算(Int) -> Int")
  inspect(diagnostics.length(), content="0")
  inspect(tokens[2].text, content="计算")
}

///|
test "lexer reports unterminated string" {
  let (tokens, diagnostics) = lex("package \"unfinished")
  debug_inspect(tokens[1].kind, content="Invalid")
  inspect(diagnostics.length(), content="1")
  inspect(diagnostics[0].code, content="LEX001")
}

///|
test "lexer supports nested block comments" {
  let (tokens, diagnostics) = lex("/* outer /* inner */ end */ pub type X")
  inspect(diagnostics.length(), content="0")
  debug_inspect(tokens[0].kind, content="LineComment")
  debug_inspect(tokens[1].kind, content="KeywordPub")
}

///|
test "lexer reports unterminated block comment" {
  let (tokens, diagnostics) = lex("/* unfinished")
  debug_inspect(tokens[0].kind, content="Invalid")
  inspect(diagnostics[0].code, content="LEX002")
}

///|
test "lexer parses numeric forms as a single token" {
  let (tokens, _) = lex("12 1_024 3.14 6.02e23 42L")
  inspect(tokens[0].text, content="12")
  inspect(tokens[1].text, content="1_024")
  inspect(tokens[2].text, content="3.14")
  inspect(tokens[3].text, content="6.02e23")
  inspect(tokens[4].text, content="42L")
}

///|
test "lexer recognizes generic punctuation" {
  let (tokens, _) = lex("Map[String, Array[Int?]]")
  let labels = tokens.map(token => token.kind.label()).join("|")
  inspect(
    labels,
    content="identifier|[|identifier|,|identifier|[|identifier|?|]|]|end of file",
  )
}

///|
test "token spans track line and column" {
  let (tokens, _) = lex("pub\n  fn run()")
  inspect(tokens[0].span.line, content="1")
  inspect(tokens[2].span.line, content="2")
  inspect(tokens[2].span.column, content="3")
}

///|
test "attributes retain their names" {
  let (tokens, _) = lex("#deprecated(\"use next\")\npub fn old()")
  debug_inspect(tokens[0].kind, content="Attribute")
  inspect(tokens[0].text, content="#deprecated")
}

///|
test "line comments do not consume newline" {
  let (tokens, _) = lex("// note\npub const X : Int")
  debug_inspect(tokens[0].kind, content="LineComment")
  debug_inspect(tokens[1].kind, content="Newline")
  debug_inspect(tokens[2].kind, content="KeywordPub")
}

///|
test "unknown character produces recoverable token" {
  let (tokens, diagnostics) = lex("pub fn x() -> Int `")
  debug_inspect(tokens[tokens.length() - 2].kind, content="Invalid")
  debug_inspect(diagnostics[0].level, content="Warning")
}

///|
test "type variables are distinct tokens" {
  let (tokens, _) = lex("pub fn id['T]('T) -> 'T")
  debug_inspect(tokens[4].kind, content="TypeVariable")
  inspect(tokens[4].text, content="'T")
}

///|
test "empty input only yields eof" {
  let (tokens, diagnostics) = lex("")
  inspect(tokens.length(), content="1")
  debug_inspect(tokens[0].kind, content="EndOfFile")
  inspect(diagnostics.length(), content="0")
}
