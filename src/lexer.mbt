///|
/// Token categories understood by the `.mbti` lexer.
pub(all) enum TokenKind {
  Identifier
  TypeVariable
  StringLiteral
  NumberLiteral
  DocComment
  LineComment
  Attribute
  KeywordPackage
  KeywordImport
  KeywordPub
  KeywordOpen
  KeywordAll
  KeywordPriv
  KeywordFn
  KeywordAsync
  KeywordConst
  KeywordLet
  KeywordType
  KeywordStruct
  KeywordEnum
  KeywordError
  KeywordTrait
  KeywordImpl
  KeywordFor
  KeywordWith
  KeywordMut
  KeywordRaise
  KeywordDerive
  KeywordAs
  LeftParen
  RightParen
  LeftBracket
  RightBracket
  LeftBrace
  RightBrace
  Less
  Greater
  Comma
  Colon
  Semicolon
  Dot
  Question
  Bang
  Equal
  Arrow
  FatArrow
  Pipe
  Ampersand
  At
  Hash
  Plus
  Minus
  Star
  Slash
  Newline
  EndOfFile
  Invalid
} derive(Show, Debug, Eq)

///|
pub(all) struct Token {
  kind : TokenKind
  text : String
  span : SourceSpan
} derive(Debug, Eq)

///|
/// A stateful lexer. It intentionally retains comments and line breaks so
/// documentation and precise diagnostics can be reconstructed by the parser.
priv struct Lexer {
  chars : Array[Char]
  mut index : Int
  mut line : Int
  mut column : Int
  diagnostics : Array[Diagnostic]
}

///|
fn Lexer::new(source : String) -> Lexer {
  {
    chars: source.iter().collect(),
    index: 0,
    line: 1,
    column: 1,
    diagnostics: [],
  }
}

///|
fn Lexer::at_end(self : Lexer) -> Bool {
  self.index >= self.chars.length()
}

///|
fn Lexer::peek(self : Lexer) -> Char? {
  if self.at_end() {
    None
  } else {
    Some(self.chars[self.index])
  }
}

///|
fn Lexer::peek_n(self : Lexer, offset : Int) -> Char? {
  let pos = self.index + offset
  if pos < 0 || pos >= self.chars.length() {
    None
  } else {
    Some(self.chars[pos])
  }
}

///|
fn Lexer::advance(self : Lexer) -> Char? {
  if self.at_end() {
    return None
  }
  let ch = self.chars[self.index]
  self.index = self.index + 1
  if ch == '\n' {
    self.line = self.line + 1
    self.column = 1
  } else {
    self.column = self.column + 1
  }
  Some(ch)
}

///|
fn Lexer::match_char(self : Lexer, expected : Char) -> Bool {
  match self.peek() {
    Some(ch) if ch == expected => {
      ignore(self.advance())
      true
    }
    _ => false
  }
}

///|
fn chars_to_string(chars : Array[Char], start : Int, end : Int) -> String {
  let builder = StringBuilder(size_hint=end - start)
  let mut i = start
  while i < end && i < chars.length() {
    builder.write_char(chars[i])
    i = i + 1
  }
  builder.to_string()
}

///|
fn Lexer::make_token(
  self : Lexer,
  kind : TokenKind,
  start : Int,
  start_line : Int,
  start_column : Int,
) -> Token {
  {
    kind,
    text: chars_to_string(self.chars, start, self.index),
    span: { start, end: self.index, line: start_line, column: start_column },
  }
}

///|
fn is_ascii_letter(ch : Char) -> Bool {
  (ch >= 'a' && ch <= 'z') || (ch >= 'A' && ch <= 'Z')
}

///|
fn is_ascii_digit(ch : Char) -> Bool {
  ch >= '0' && ch <= '9'
}

///|
fn is_identifier_start(ch : Char) -> Bool {
  is_ascii_letter(ch) || ch == '_' || ch.to_int() > 127
}

///|
fn is_identifier_continue(ch : Char) -> Bool {
  is_identifier_start(ch) || is_ascii_digit(ch) || ch == '$'
}

///|
fn char_satisfies(value : Char?, predicate : (Char) -> Bool) -> Bool {
  match value {
    Some(ch) => predicate(ch)
    None => false
  }
}

///|
fn keyword_kind(text : String) -> TokenKind {
  match text {
    "package" => KeywordPackage
    "import" => KeywordImport
    "pub" => KeywordPub
    "open" => KeywordOpen
    "all" => KeywordAll
    "priv" => KeywordPriv
    "fn" => KeywordFn
    "async" => KeywordAsync
    "const" => KeywordConst
    "let" => KeywordLet
    "type" => KeywordType
    "struct" => KeywordStruct
    "enum" => KeywordEnum
    "error" => KeywordError
    "trait" => KeywordTrait
    "impl" => KeywordImpl
    "for" => KeywordFor
    "with" => KeywordWith
    "mut" => KeywordMut
    "raise" => KeywordRaise
    "derive" => KeywordDerive
    "as" => KeywordAs
    _ => Identifier
  }
}

///|
fn Lexer::scan_identifier(
  self : Lexer,
  start : Int,
  start_line : Int,
  start_column : Int,
) -> Token {
  while char_satisfies(self.peek(), is_identifier_continue) {
    ignore(self.advance())
  }
  let text = chars_to_string(self.chars, start, self.index)
  {
    kind: keyword_kind(text),
    text,
    span: { start, end: self.index, line: start_line, column: start_column },
  }
}

///|
fn Lexer::scan_type_variable(
  self : Lexer,
  start : Int,
  start_line : Int,
  start_column : Int,
) -> Token {
  while char_satisfies(self.peek(), is_identifier_continue) {
    ignore(self.advance())
  }
  self.make_token(TypeVariable, start, start_line, start_column)
}

///|
fn Lexer::scan_number(
  self : Lexer,
  start : Int,
  start_line : Int,
  start_column : Int,
) -> Token {
  while char_satisfies(self.peek(), fn(ch) { is_ascii_digit(ch) || ch == '_' }) {
    ignore(self.advance())
  }
  if self.peek() == Some('.') && char_satisfies(self.peek_n(1), is_ascii_digit) {
    ignore(self.advance())
    while char_satisfies(self.peek(), fn(ch) { is_ascii_digit(ch) || ch == '_' }) {
      ignore(self.advance())
    }
  }
  match self.peek() {
    Some('e') | Some('E') => {
      ignore(self.advance())
      match self.peek() {
        Some('+') | Some('-') => ignore(self.advance())
        _ => ()
      }
      while char_satisfies(self.peek(), fn(ch) {
              is_ascii_digit(ch) || ch == '_'
            }) {
        ignore(self.advance())
      }
    }
    _ => ()
  }
  while char_satisfies(self.peek(), is_ascii_letter) {
    ignore(self.advance())
  }
  self.make_token(NumberLiteral, start, start_line, start_column)
}

///|
fn Lexer::scan_string(
  self : Lexer,
  start : Int,
  start_line : Int,
  start_column : Int,
) -> Token {
  let mut escaped = false
  while !self.at_end() {
    guard self.advance() is Some(ch) else { break }
    if escaped {
      escaped = false
    } else if ch == '\\' {
      escaped = true
    } else if ch == '"' {
      return self.make_token(StringLiteral, start, start_line, start_column)
    }
  }
  self.diagnostics.push({
    level: Error,
    code: "LEX001",
    message: "unterminated string literal",
    span: Some({
      start,
      end: self.index,
      line: start_line,
      column: start_column,
    }),
  })
  self.make_token(Invalid, start, start_line, start_column)
}

///|
fn Lexer::scan_line_comment(
  self : Lexer,
  start : Int,
  start_line : Int,
  start_column : Int,
  doc : Bool,
) -> Token {
  while char_satisfies(self.peek(), fn(ch) { ch != '\n' }) {
    ignore(self.advance())
  }
  self.make_token(
    if doc {
      DocComment
    } else {
      LineComment
    },
    start,
    start_line,
    start_column,
  )
}

///|
fn Lexer::scan_block_comment(
  self : Lexer,
  start : Int,
  start_line : Int,
  start_column : Int,
) -> Token {
  let mut depth = 1
  while !self.at_end() && depth > 0 {
    if self.peek() == Some('/') && self.peek_n(1) == Some('*') {
      ignore(self.advance())
      ignore(self.advance())
      depth = depth + 1
    } else if self.peek() == Some('*') && self.peek_n(1) == Some('/') {
      ignore(self.advance())
      ignore(self.advance())
      depth = depth - 1
    } else {
      ignore(self.advance())
    }
  }
  if depth > 0 {
    self.diagnostics.push({
      level: Error,
      code: "LEX002",
      message: "unterminated block comment",
      span: Some({
        start,
        end: self.index,
        line: start_line,
        column: start_column,
      }),
    })
    self.make_token(Invalid, start, start_line, start_column)
  } else {
    self.make_token(LineComment, start, start_line, start_column)
  }
}

///|
fn Lexer::scan_attribute(
  self : Lexer,
  start : Int,
  start_line : Int,
  start_column : Int,
) -> Token {
  while char_satisfies(self.peek(), fn(ch) {
          is_identifier_continue(ch) || ch == '.' || ch == '-'
        }) {
    ignore(self.advance())
  }
  self.make_token(Attribute, start, start_line, start_column)
}

///|
fn Lexer::next_token(self : Lexer) -> Token {
  while char_satisfies(self.peek(), fn(ch) {
          ch == ' ' || ch == '\t' || ch == '\r'
        }) {
    ignore(self.advance())
  }
  let start = self.index
  let start_line = self.line
  let start_column = self.column
  guard self.advance() is Some(ch) else {
    return {
      kind: EndOfFile,
      text: "",
      span: { start, end: start, line: start_line, column: start_column },
    }
  }
  if is_identifier_start(ch) {
    return self.scan_identifier(start, start_line, start_column)
  }
  if is_ascii_digit(ch) {
    return self.scan_number(start, start_line, start_column)
  }
  match ch {
    '\n' => self.make_token(Newline, start, start_line, start_column)
    '"' => self.scan_string(start, start_line, start_column)
    '\'' =>
      if char_satisfies(self.peek(), is_identifier_start) {
        self.scan_type_variable(start, start_line, start_column)
      } else {
        self.make_token(Invalid, start, start_line, start_column)
      }
    '/' =>
      if self.match_char('/') {
        let doc = self.match_char('/')
        self.scan_line_comment(start, start_line, start_column, doc)
      } else if self.match_char('*') {
        self.scan_block_comment(start, start_line, start_column)
      } else {
        self.make_token(Slash, start, start_line, start_column)
      }
    '#' =>
      if char_satisfies(self.peek(), is_identifier_start) {
        self.scan_attribute(start, start_line, start_column)
      } else {
        self.make_token(Hash, start, start_line, start_column)
      }
    '-' =>
      if self.match_char('>') {
        self.make_token(Arrow, start, start_line, start_column)
      } else {
        self.make_token(Minus, start, start_line, start_column)
      }
    '=' =>
      if self.match_char('>') {
        self.make_token(FatArrow, start, start_line, start_column)
      } else {
        self.make_token(Equal, start, start_line, start_column)
      }
    '(' => self.make_token(LeftParen, start, start_line, start_column)
    ')' => self.make_token(RightParen, start, start_line, start_column)
    '[' => self.make_token(LeftBracket, start, start_line, start_column)
    ']' => self.make_token(RightBracket, start, start_line, start_column)
    '{' => self.make_token(LeftBrace, start, start_line, start_column)
    '}' => self.make_token(RightBrace, start, start_line, start_column)
    '<' => self.make_token(Less, start, start_line, start_column)
    '>' => self.make_token(Greater, start, start_line, start_column)
    ',' => self.make_token(Comma, start, start_line, start_column)
    ':' => self.make_token(Colon, start, start_line, start_column)
    ';' => self.make_token(Semicolon, start, start_line, start_column)
    '.' => self.make_token(Dot, start, start_line, start_column)
    '?' => self.make_token(Question, start, start_line, start_column)
    '!' => self.make_token(Bang, start, start_line, start_column)
    '|' => self.make_token(Pipe, start, start_line, start_column)
    '&' => self.make_token(Ampersand, start, start_line, start_column)
    '@' => self.make_token(At, start, start_line, start_column)
    '+' => self.make_token(Plus, start, start_line, start_column)
    '*' => self.make_token(Star, start, start_line, start_column)
    _ => {
      let token = self.make_token(Invalid, start, start_line, start_column)
      self.diagnostics.push({
        level: Warning,
        code: "LEX003",
        message: "unrecognized character: \{token.text}",
        span: Some(token.span),
      })
      token
    }
  }
}

///|
/// Tokenize a complete interface file. The EOF token is always included.
pub fn lex(source : String) -> (Array[Token], Array[Diagnostic]) {
  let lexer = Lexer::new(source)
  let tokens : Array[Token] = []
  while true {
    let token = lexer.next_token()
    tokens.push(token)
    if token.kind == EndOfFile {
      break
    }
  }
  (tokens, lexer.diagnostics)
}

///|
/// Human-readable token category used by diagnostics and debug reports.
pub fn TokenKind::label(self : TokenKind) -> String {
  match self {
    Identifier => "identifier"
    TypeVariable => "type variable"
    StringLiteral => "string"
    NumberLiteral => "number"
    DocComment => "documentation comment"
    LineComment => "comment"
    Attribute => "attribute"
    KeywordPackage => "package"
    KeywordImport => "import"
    KeywordPub => "pub"
    KeywordOpen => "open"
    KeywordAll => "all"
    KeywordPriv => "priv"
    KeywordFn => "fn"
    KeywordAsync => "async"
    KeywordConst => "const"
    KeywordLet => "let"
    KeywordType => "type"
    KeywordStruct => "struct"
    KeywordEnum => "enum"
    KeywordError => "error"
    KeywordTrait => "trait"
    KeywordImpl => "impl"
    KeywordFor => "for"
    KeywordWith => "with"
    KeywordMut => "mut"
    KeywordRaise => "raise"
    KeywordDerive => "derive"
    KeywordAs => "as"
    LeftParen => "("
    RightParen => ")"
    LeftBracket => "["
    RightBracket => "]"
    LeftBrace => "{"
    RightBrace => "}"
    Less => "<"
    Greater => ">"
    Comma => ","
    Colon => ":"
    Semicolon => ";"
    Dot => "."
    Question => "?"
    Bang => "!"
    Equal => "="
    Arrow => "->"
    FatArrow => "=>"
    Pipe => "|"
    Ampersand => "&"
    At => "@"
    Hash => "#"
    Plus => "+"
    Minus => "-"
    Star => "*"
    Slash => "/"
    Newline => "newline"
    EndOfFile => "end of file"
    Invalid => "invalid token"
  }
}
