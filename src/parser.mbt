///|
/// Recursive-descent parser for the public surface represented by `.mbti`.
priv struct InterfaceParser {
  tokens : Array[Token]
  mut index : Int
  diagnostics : Array[Diagnostic]
  mut pending_docs : String
  pending_attributes : Array[Attribute]
  source_name : String
}

///|
fn InterfaceParser::new(
  tokens : Array[Token],
  diagnostics : Array[Diagnostic],
  source_name : String,
) -> InterfaceParser {
  {
    tokens,
    index: 0,
    diagnostics,
    pending_docs: "",
    pending_attributes: [],
    source_name,
  }
}

///|
fn InterfaceParser::current(self : InterfaceParser) -> Token {
  if self.index >= self.tokens.length() {
    { kind: EndOfFile, text: "", span: SourceSpan::unknown() }
  } else {
    self.tokens[self.index]
  }
}

///|
fn InterfaceParser::previous(self : InterfaceParser) -> Token {
  if self.index <= 0 {
    { kind: EndOfFile, text: "", span: SourceSpan::unknown() }
  } else {
    self.tokens[self.index - 1]
  }
}

///|
fn InterfaceParser::at_end(self : InterfaceParser) -> Bool {
  self.current().kind == EndOfFile
}

///|
fn InterfaceParser::advance(self : InterfaceParser) -> Token {
  let token = self.current()
  if !self.at_end() {
    self.index = self.index + 1
  }
  token
}

///|
fn InterfaceParser::check(self : InterfaceParser, kind : TokenKind) -> Bool {
  self.current().kind == kind
}

///|
fn InterfaceParser::match_kind(
  self : InterfaceParser,
  kind : TokenKind,
) -> Bool {
  if self.check(kind) {
    ignore(self.advance())
    true
  } else {
    false
  }
}

///|
fn InterfaceParser::error_at_current(
  self : InterfaceParser,
  code : String,
  message : String,
) -> Unit {
  self.diagnostics.push({
    level: Error,
    code,
    message,
    span: Some(self.current().span),
  })
}

///|
fn InterfaceParser::warning_at_current(
  self : InterfaceParser,
  code : String,
  message : String,
) -> Unit {
  self.diagnostics.push({
    level: Warning,
    code,
    message,
    span: Some(self.current().span),
  })
}

///|
fn trim_doc_marker(text : String) -> String {
  let chars : Array[Char] = text.iter().collect()
  let mut start = 0
  while start < chars.length() && chars[start] == '/' {
    start = start + 1
  }
  if start < chars.length() && chars[start] == ' ' {
    start = start + 1
  }
  chars_to_string(chars, start, chars.length())
}

///|
fn InterfaceParser::collect_trivia(self : InterfaceParser) -> Unit {
  while true {
    match self.current().kind {
      Newline | LineComment => ignore(self.advance())
      DocComment => {
        let line = trim_doc_marker(self.advance().text)
        if self.pending_docs == "" {
          self.pending_docs = line
        } else {
          self.pending_docs = self.pending_docs + "\n" + line
        }
      }
      Attribute => {
        let token = self.advance()
        let mut arguments = ""
        if self.check(LeftParen) {
          let start = self.index
          ignore(self.consume_balanced(LeftParen, RightParen))
          arguments = render_tokens(self.tokens, start, self.index)
        }
        let name_chars : Array[Char] = token.text.iter().collect()
        self.pending_attributes.push({
          name: if name_chars.length() > 1 {
            chars_to_string(name_chars, 1, name_chars.length())
          } else {
            ""
          },
          arguments,
        })
        while self.match_kind(Newline) {

        }
      }
      _ => break
    }
  }
}

///|
fn InterfaceParser::take_docs(self : InterfaceParser) -> String {
  let docs = self.pending_docs
  self.pending_docs = ""
  docs
}

///|
fn InterfaceParser::take_attributes(self : InterfaceParser) -> Array[Attribute] {
  let result = self.pending_attributes.copy()
  self.pending_attributes.clear()
  result
}

///|
fn InterfaceParser::consume_balanced(
  self : InterfaceParser,
  open : TokenKind,
  close : TokenKind,
) -> Bool {
  if !self.match_kind(open) {
    return false
  }
  let mut depth = 1
  while !self.at_end() && depth > 0 {
    let token = self.advance()
    if token.kind == open {
      depth = depth + 1
    } else if token.kind == close {
      depth = depth - 1
    }
  }
  depth == 0
}

///|
fn token_needs_space(previous : TokenKind, current : TokenKind) -> Bool {
  match (previous, current) {
    (LeftParen, _) | (LeftBracket, _) | (Less, _) | (At, _) | (Dot, _) => false
    (_, RightParen)
    | (_, RightBracket)
    | (_, Greater)
    | (_, Comma)
    | (_, Dot) => false
    (_, Question) | (_, Bang) => false
    (Colon, _) => true
    (_, Colon) => false
    (_, LeftParen) | (_, LeftBracket) | (_, Less) => false
    (Arrow, _) | (FatArrow, _) => true
    (_, Arrow) | (_, FatArrow) => true
    (Newline, _) | (_, Newline) => false
    _ => true
  }
}

///|
/// Render a token range into a stable representation. Whitespace and comments
/// are normalized so formatting-only changes never appear as API changes.
fn render_tokens(tokens : Array[Token], start : Int, end : Int) -> String {
  let builder = StringBuilder()
  let mut wrote = false
  let mut previous = Invalid
  let mut i = start
  while i < end && i < tokens.length() {
    let token = tokens[i]
    match token.kind {
      Newline | LineComment | DocComment | EndOfFile => ()
      _ => {
        if wrote && token_needs_space(previous, token.kind) {
          builder.write_char(' ')
        }
        builder.write_string(token.text)
        previous = token.kind
        wrote = true
      }
    }
    i = i + 1
  }
  builder.to_string()
}

///|
fn unquote(text : String) -> String {
  let chars : Array[Char] = text.iter().collect()
  if chars.length() >= 2 && chars[0] == '"' && chars[chars.length() - 1] == '"' {
    chars_to_string(chars, 1, chars.length() - 1)
  } else {
    text
  }
}

///|
fn InterfaceParser::expect_identifier(
  self : InterfaceParser,
  context : String,
) -> String {
  if self.check(Identifier) || self.check(TypeVariable) {
    self.advance().text
  } else {
    self.error_at_current("PAR001", "expected identifier for " + context)
    "<missing>"
  }
}

///|
fn InterfaceParser::parse_visibility(self : InterfaceParser) -> Visibility {
  if self.match_kind(KeywordPub) {
    if self.match_kind(LeftParen) {
      let visibility = if self.match_kind(KeywordOpen) {
        PublicOpen
      } else if self.match_kind(KeywordAll) {
        PublicAll
      } else {
        self.warning_at_current("PAR002", "unknown public visibility modifier")
        Public
      }
      if !self.match_kind(RightParen) {
        self.error_at_current(
          "PAR003", "expected ')' after visibility modifier",
        )
      }
      visibility
    } else {
      Public
    }
  } else if self.match_kind(KeywordPriv) {
    Private
  } else {
    Private
  }
}

///|
fn InterfaceParser::parse_package(self : InterfaceParser) -> String {
  if !self.match_kind(KeywordPackage) {
    return ""
  }
  let name = if self.check(StringLiteral) {
    unquote(self.advance().text)
  } else {
    self.expect_identifier("package name")
  }
  ignore(self.match_kind(Semicolon))
  name
}

///|
fn InterfaceParser::parse_imports(self : InterfaceParser) -> Array[String] {
  let imports : Array[String] = []
  if !self.match_kind(KeywordImport) {
    return imports
  }
  if !self.match_kind(LeftBrace) {
    self.error_at_current("PAR004", "expected '{' after import")
    return imports
  }
  while !self.at_end() && !self.check(RightBrace) {
    if self.check(StringLiteral) {
      imports.push(unquote(self.advance().text))
      while !self.at_end() &&
            !self.check(Comma) &&
            !self.check(Newline) &&
            !self.check(RightBrace) {
        ignore(self.advance())
      }
    } else {
      ignore(self.advance())
    }
    ignore(self.match_kind(Comma))
    while self.match_kind(Newline) {

    }
  }
  if !self.match_kind(RightBrace) {
    self.error_at_current("PAR005", "unterminated import block")
  }
  imports
}

///|
fn InterfaceParser::parse_type_parameters(
  self : InterfaceParser,
) -> Array[TypeParameter] {
  let result : Array[TypeParameter] = []
  if !self.match_kind(LeftBracket) {
    return result
  }
  while !self.at_end() && !self.check(RightBracket) {
    let name = self.expect_identifier("type parameter")
    let constraints : Array[String] = []
    if self.match_kind(Colon) {
      let start = self.index
      let mut square = 0
      let mut paren = 0
      while !self.at_end() {
        let kind = self.current().kind
        if square == 0 && paren == 0 && (kind == Comma || kind == RightBracket) {
          break
        }
        if kind == LeftBracket {
          square = square + 1
        }
        if kind == RightBracket {
          square = square - 1
        }
        if kind == LeftParen {
          paren = paren + 1
        }
        if kind == RightParen {
          paren = paren - 1
        }
        ignore(self.advance())
      }
      let rendered = render_tokens(self.tokens, start, self.index)
      let pieces = rendered.split("+").collect()
      for piece in pieces {
        constraints.push(piece.trim().to_owned())
      }
    }
    result.push({ name, constraints })
    if !self.match_kind(Comma) {
      break
    }
  }
  if !self.match_kind(RightBracket) {
    self.error_at_current("PAR006", "unterminated type parameter list")
  }
  result
}

///|
fn InterfaceParser::scan_until_parameter_boundary(
  self : InterfaceParser,
) -> Int {
  let mut paren = 0
  let mut square = 0
  let mut angle = 0
  let mut brace = 0
  while !self.at_end() {
    let kind = self.current().kind
    if paren == 0 &&
      square == 0 &&
      angle == 0 &&
      brace == 0 &&
      (kind == Comma || kind == RightParen) {
      break
    }
    match kind {
      LeftParen => paren = paren + 1
      RightParen => paren = paren - 1
      LeftBracket => square = square + 1
      RightBracket => square = square - 1
      Less => angle = angle + 1
      Greater => angle = angle - 1
      LeftBrace => brace = brace + 1
      RightBrace => brace = brace - 1
      _ => ()
    }
    ignore(self.advance())
  }
  self.index
}

///|
fn find_top_level_colon(tokens : Array[Token], start : Int, end : Int) -> Int {
  let mut paren = 0
  let mut square = 0
  let mut angle = 0
  let mut i = start
  while i < end {
    match tokens[i].kind {
      LeftParen => paren = paren + 1
      RightParen => paren = paren - 1
      LeftBracket => square = square + 1
      RightBracket => square = square - 1
      Less => angle = angle + 1
      Greater => angle = angle - 1
      Colon if paren == 0 && square == 0 && angle == 0 => return i
      _ => ()
    }
    i = i + 1
  }
  -1
}

///|
fn InterfaceParser::parse_parameters(
  self : InterfaceParser,
) -> Array[Parameter] {
  let parameters : Array[Parameter] = []
  if !self.match_kind(LeftParen) {
    self.error_at_current("PAR007", "expected parameter list")
    return parameters
  }
  while !self.at_end() && !self.check(RightParen) {
    let start = self.index
    let end = self.scan_until_parameter_boundary()
    let colon = find_top_level_colon(self.tokens, start, end)
    let mut label : String? = None
    let mut name : String? = None
    let mut optional = false
    let mut autofill = false
    let type_repr = if colon >= 0 {
      if colon > start {
        let candidate = self.tokens[start].text
        name = Some(candidate)
        label = Some(candidate)
        let mut i = start + 1
        while i < colon {
          if self.tokens[i].kind == Question {
            optional = true
          }
          if self.tokens[i].kind == Attribute &&
            self.tokens[i].text == "#autofill" {
            autofill = true
          }
          i = i + 1
        }
      }
      render_tokens(self.tokens, colon + 1, end)
    } else {
      render_tokens(self.tokens, start, end)
    }
    parameters.push({ label, name, type_repr, optional, autofill })
    if !self.match_kind(Comma) {
      break
    }
  }
  if !self.match_kind(RightParen) {
    self.error_at_current("PAR008", "unterminated parameter list")
  }
  parameters
}

///|
fn InterfaceParser::parse_qualified_name(
  self : InterfaceParser,
) -> (String?, String) {
  let parts : Array[String] = []
  if self.match_kind(At) {
    parts.push("@" + self.expect_identifier("package qualifier"))
    ignore(self.match_kind(Dot))
  }
  parts.push(self.expect_identifier("API name"))
  while self.match_kind(Dot) {
    parts.push(self.expect_identifier("qualified name"))
  }
  if self.match_kind(Colon) {
    if self.match_kind(Colon) {
      let owner = parts.join(".")
      let name = self.expect_identifier("method name")
      (Some(owner), name)
    } else {
      (None, parts.join("."))
    }
  } else {
    (None, parts.join("."))
  }
}

///|
fn InterfaceParser::parse_return_and_error(
  self : InterfaceParser,
) -> (String, String?) {
  let mut return_type = "Unit"
  let mut error_type : String? = None
  if self.match_kind(Arrow) {
    let start = self.index
    let mut paren = 0
    let mut square = 0
    while !self.at_end() {
      let kind = self.current().kind
      if paren == 0 &&
        square == 0 &&
        (
          kind == KeywordRaise ||
          kind == Newline ||
          kind == Semicolon ||
          kind == LeftBrace
        ) {
        break
      }
      if kind == LeftParen {
        paren = paren + 1
      }
      if kind == RightParen {
        paren = paren - 1
      }
      if kind == LeftBracket {
        square = square + 1
      }
      if kind == RightBracket {
        square = square - 1
      }
      ignore(self.advance())
    }
    return_type = render_tokens(self.tokens, start, self.index)
  }
  if self.match_kind(KeywordRaise) || self.match_kind(Bang) {
    let start = self.index
    while !self.at_end() &&
          !self.check(Newline) &&
          !self.check(Semicolon) &&
          !self.check(LeftBrace) {
      ignore(self.advance())
    }
    error_type = Some(render_tokens(self.tokens, start, self.index))
  }
  (return_type, error_type)
}

///|
fn empty_api_item(
  kind : ApiKind,
  visibility : Visibility,
  name : String,
  docs : String,
  attributes : Array[Attribute],
  span : SourceSpan,
) -> ApiItem {
  {
    kind,
    visibility,
    name,
    owner: None,
    type_params: [],
    parameters: [],
    return_type: "",
    error_type: None,
    async_: false,
    fields: [],
    variants: [],
    methods: [],
    attributes,
    raw_signature: "",
    docs,
    span,
  }
}

///|
fn InterfaceParser::finish_line(self : InterfaceParser) -> Unit {
  while !self.at_end() && !self.check(Newline) {
    if self.check(LeftBrace) {
      ignore(self.consume_balanced(LeftBrace, RightBrace))
      break
    }
    ignore(self.advance())
  }
  ignore(self.match_kind(Newline))
}

///|
fn InterfaceParser::parse_function(
  self : InterfaceParser,
  visibility : Visibility,
  docs : String,
  attributes : Array[Attribute],
  async_ : Bool,
  declaration_start : Int,
) -> ApiItem {
  let start_token = self.previous()
  let (owner, name) = self.parse_qualified_name()
  let type_params = self.parse_type_parameters()
  let parameters = self.parse_parameters()
  let (return_type, error_type) = self.parse_return_and_error()
  let signature_end = self.index
  self.finish_line()
  {
    kind: if owner is Some(_) {
      Method
    } else {
      Function
    },
    visibility,
    name,
    owner,
    type_params,
    parameters,
    return_type,
    error_type,
    async_,
    fields: [],
    variants: [],
    methods: [],
    attributes,
    raw_signature: render_tokens(self.tokens, declaration_start, signature_end),
    docs,
    span: start_token.span,
  }
}

///|
fn InterfaceParser::parse_field(self : InterfaceParser) -> Field? {
  while self.match_kind(Newline) || self.match_kind(Comma) {

  }
  if self.check(RightBrace) || self.at_end() {
    return None
  }
  let visibility = self.parse_visibility()
  let mutable_ = self.match_kind(KeywordMut)
  if !self.check(Identifier) {
    self.warning_at_current("PAR009", "skipping unrecognized struct field")
    self.finish_line()
    return None
  }
  let name = self.advance().text
  let optional = self.match_kind(Question)
  if !self.match_kind(Colon) {
    self.error_at_current("PAR010", "expected ':' after field name")
    self.finish_line()
    return None
  }
  let start = self.index
  let mut square = 0
  let mut paren = 0
  while !self.at_end() {
    let kind = self.current().kind
    if square == 0 &&
      paren == 0 &&
      (kind == Comma || kind == Newline || kind == RightBrace) {
      break
    }
    if kind == LeftBracket {
      square = square + 1
    }
    if kind == RightBracket {
      square = square - 1
    }
    if kind == LeftParen {
      paren = paren + 1
    }
    if kind == RightParen {
      paren = paren - 1
    }
    ignore(self.advance())
  }
  Some({
    name,
    type_repr: render_tokens(self.tokens, start, self.index),
    mutable_,
    visibility,
    optional,
  })
}

///|
fn InterfaceParser::parse_struct_body(self : InterfaceParser) -> Array[Field] {
  let fields : Array[Field] = []
  if !self.match_kind(LeftBrace) {
    return fields
  }
  while !self.at_end() && !self.check(RightBrace) {
    match self.parse_field() {
      Some(field) => fields.push(field)
      None => ()
    }
  }
  if !self.match_kind(RightBrace) {
    self.error_at_current("PAR011", "unterminated struct body")
  }
  fields
}

///|
fn InterfaceParser::parse_variant(self : InterfaceParser) -> Variant? {
  while self.match_kind(Newline) ||
        self.match_kind(Comma) ||
        self.match_kind(Pipe) {

  }
  if self.check(RightBrace) || self.at_end() {
    return None
  }
  if !self.check(Identifier) {
    self.warning_at_current("PAR012", "skipping unrecognized enum variant")
    self.finish_line()
    return None
  }
  let name = self.advance().text
  let payload : Array[String] = []
  if self.match_kind(LeftParen) {
    while !self.at_end() && !self.check(RightParen) {
      let start = self.index
      ignore(self.scan_until_parameter_boundary())
      payload.push(render_tokens(self.tokens, start, self.index))
      if !self.match_kind(Comma) {
        break
      }
    }
    if !self.match_kind(RightParen) {
      self.error_at_current("PAR013", "unterminated enum payload")
    }
  }
  Some({ name, payload })
}

///|
fn InterfaceParser::parse_enum_body(self : InterfaceParser) -> Array[Variant] {
  let variants : Array[Variant] = []
  if !self.match_kind(LeftBrace) {
    return variants
  }
  while !self.at_end() && !self.check(RightBrace) {
    match self.parse_variant() {
      Some(variant) => variants.push(variant)
      None => ()
    }
  }
  if !self.match_kind(RightBrace) {
    self.error_at_current("PAR014", "unterminated enum body")
  }
  variants
}

///|
fn InterfaceParser::parse_type_declaration(
  self : InterfaceParser,
  kind : ApiKind,
  visibility : Visibility,
  docs : String,
  attributes : Array[Attribute],
  declaration_start : Int,
) -> ApiItem {
  let start_token = self.previous()
  let name = self.expect_identifier("type name")
  let type_params = self.parse_type_parameters()
  let mut actual_kind = kind
  let mut return_type = ""
  let fields : Array[Field] = []
  let variants : Array[Variant] = []
  if kind == Type && self.match_kind(Equal) {
    actual_kind = TypeAlias
    let start = self.index
    while !self.at_end() && !self.check(Newline) && !self.check(Semicolon) {
      ignore(self.advance())
    }
    return_type = render_tokens(self.tokens, start, self.index)
  } else if kind == Struct {
    for field in self.parse_struct_body() {
      fields.push(field)
    }
  } else if kind == Enum {
    for variant in self.parse_enum_body() {
      variants.push(variant)
    }
  }
  let signature_end = self.index
  self.finish_line()
  let item = empty_api_item(
    actual_kind,
    visibility,
    name,
    docs,
    attributes,
    start_token.span,
  )
  item.type_params = type_params
  item.return_type = return_type
  item.fields = fields
  item.variants = variants
  item.raw_signature = render_tokens(
    self.tokens,
    declaration_start,
    signature_end,
  )
  item
}

///|
fn InterfaceParser::parse_error_declaration(
  self : InterfaceParser,
  visibility : Visibility,
  docs : String,
  attributes : Array[Attribute],
  declaration_start : Int,
) -> ApiItem {
  let start_token = self.previous()
  let name = self.expect_identifier("error name")
  let mut payload = ""
  if self.match_kind(LeftParen) {
    let start = self.index
    let mut depth = 1
    while !self.at_end() && depth > 0 {
      if self.check(LeftParen) {
        depth = depth + 1
      }
      if self.check(RightParen) {
        depth = depth - 1
        if depth == 0 {
          break
        }
      }
      ignore(self.advance())
    }
    payload = render_tokens(self.tokens, start, self.index)
    ignore(self.match_kind(RightParen))
  }
  let signature_end = self.index
  self.finish_line()
  let item = empty_api_item(
    ErrorType,
    visibility,
    name,
    docs,
    attributes,
    start_token.span,
  )
  item.return_type = payload
  item.raw_signature = render_tokens(
    self.tokens,
    declaration_start,
    signature_end,
  )
  item
}

///|
fn InterfaceParser::parse_value_declaration(
  self : InterfaceParser,
  kind : ApiKind,
  visibility : Visibility,
  docs : String,
  attributes : Array[Attribute],
  declaration_start : Int,
) -> ApiItem {
  let start_token = self.previous()
  let name = self.expect_identifier("value name")
  ignore(self.match_kind(Colon))
  let type_start = self.index
  while !self.at_end() &&
        !self.check(Equal) &&
        !self.check(Newline) &&
        !self.check(Semicolon) {
    ignore(self.advance())
  }
  let type_repr = render_tokens(self.tokens, type_start, self.index)
  let signature_end = self.index
  self.finish_line()
  let item = empty_api_item(
    kind,
    visibility,
    name,
    docs,
    attributes,
    start_token.span,
  )
  item.return_type = type_repr
  item.raw_signature = render_tokens(
    self.tokens,
    declaration_start,
    signature_end,
  )
  item
}

///|
fn InterfaceParser::parse_trait_body(self : InterfaceParser) -> Array[ApiItem] {
  let methods : Array[ApiItem] = []
  if !self.match_kind(LeftBrace) {
    return methods
  }
  while !self.at_end() && !self.check(RightBrace) {
    self.collect_trivia()
    if self.check(RightBrace) {
      break
    }
    let docs = self.take_docs()
    let attrs = self.take_attributes()
    let start = self.index
    let async_ = self.match_kind(KeywordAsync)
    if self.match_kind(KeywordFn) {
      let item = self.parse_function(Private, docs, attrs, async_, start)
      item.kind = TraitMethod
      methods.push(item)
    } else {
      self.warning_at_current("PAR015", "skipping unsupported trait member")
      self.finish_line()
    }
  }
  ignore(self.match_kind(RightBrace))
  methods
}

///|
fn InterfaceParser::parse_trait_declaration(
  self : InterfaceParser,
  visibility : Visibility,
  docs : String,
  attributes : Array[Attribute],
  declaration_start : Int,
) -> ApiItem {
  let start_token = self.previous()
  let name = self.expect_identifier("trait name")
  let type_params = self.parse_type_parameters()
  let methods = self.parse_trait_body()
  let signature_end = self.index
  self.finish_line()
  let item = empty_api_item(
    Trait,
    visibility,
    name,
    docs,
    attributes,
    start_token.span,
  )
  item.type_params = type_params
  item.methods = methods
  item.raw_signature = render_tokens(
    self.tokens,
    declaration_start,
    signature_end,
  )
  item
}

///|
fn InterfaceParser::parse_declaration(self : InterfaceParser) -> ApiItem? {
  self.collect_trivia()
  if self.at_end() {
    return None
  }
  let declaration_start = self.index
  let docs = self.take_docs()
  let attributes = self.take_attributes()
  let visibility = self.parse_visibility()
  let async_ = self.match_kind(KeywordAsync)
  if self.match_kind(KeywordFn) {
    Some(
      self.parse_function(
        visibility, docs, attributes, async_, declaration_start,
      ),
    )
  } else if self.match_kind(KeywordConst) {
    Some(
      self.parse_value_declaration(
        Constant,
        visibility,
        docs,
        attributes,
        declaration_start,
      ),
    )
  } else if self.match_kind(KeywordLet) {
    Some(
      self.parse_value_declaration(
        LetBinding,
        visibility,
        docs,
        attributes,
        declaration_start,
      ),
    )
  } else if self.match_kind(KeywordType) {
    Some(
      self.parse_type_declaration(
        Type,
        visibility,
        docs,
        attributes,
        declaration_start,
      ),
    )
  } else if self.match_kind(KeywordStruct) {
    Some(
      self.parse_type_declaration(
        Struct,
        visibility,
        docs,
        attributes,
        declaration_start,
      ),
    )
  } else if self.match_kind(KeywordEnum) {
    Some(
      self.parse_type_declaration(
        Enum,
        visibility,
        docs,
        attributes,
        declaration_start,
      ),
    )
  } else if self.match_kind(KeywordError) {
    Some(
      self.parse_error_declaration(
        visibility, docs, attributes, declaration_start,
      ),
    )
  } else if self.match_kind(KeywordTrait) {
    Some(
      self.parse_trait_declaration(
        visibility, docs, attributes, declaration_start,
      ),
    )
  } else {
    self.warning_at_current(
      "PAR016",
      "unsupported top-level declaration beginning with " +
      self.current().kind.label(),
    )
    self.finish_line()
    None
  }
}

///|
/// Parse an `.mbti` document. Parsing is recovery-oriented: malformed or
/// future syntax produces diagnostics while recognized declarations survive.
pub fn parse_interface(
  source : String,
  source_name? : String = "<memory>",
) -> PackageInterface {
  let (tokens, lex_diagnostics) = lex(source)
  let parser = InterfaceParser::new(tokens, lex_diagnostics, source_name)
  parser.collect_trivia()
  let package_name = parser.parse_package()
  parser.collect_trivia()
  let imports = parser.parse_imports()
  let items : Array[ApiItem] = []
  while !parser.at_end() {
    match parser.parse_declaration() {
      Some(item) => if item.visibility != Private { items.push(item) }
      None => ()
    }
  }
  {
    package_name,
    imports,
    items,
    source_name: parser.source_name,
    diagnostics: parser.diagnostics,
  }
}
