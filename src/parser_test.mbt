///|
test "parser reads package and imports" {
  let interface = parse_interface(
    (
      #|package "demo/api"
      #|import {
      #|  "moonbitlang/core/json",
      #|  "demo/types" @types,
      #|}
      #|pub fn run() -> Unit
      #|,
    ),
  )
  inspect(interface.package_name, content="demo/api")
  debug_inspect(
    interface.imports,
    content="[\"moonbitlang/core/json\", \"demo/types\"]",
  )
}

///|
test "parser reads a simple function" {
  let interface = parse_interface("pub fn add(Int, Int) -> Int\n")
  inspect(interface.items.length(), content="1")
  let item = interface.items[0]
  debug_inspect(item.kind, content="Function")
  inspect(item.name, content="add")
  inspect(item.parameters.length(), content="2")
  inspect(item.parameters[0].type_repr, content="Int")
  inspect(item.return_type, content="Int")
}

///|
test "parser ignores private declarations" {
  let interface = parse_interface(
    (
      #|fn hidden() -> Unit
      #|pub fn visible() -> Unit
      #|,
    ),
  )
  inspect(interface.items.length(), content="1")
  inspect(interface.items[0].name, content="visible")
}

///|
test "parser understands public open visibility" {
  let interface = parse_interface("pub(open) trait Reader {}\n")
  debug_inspect(interface.items[0].visibility, content="PublicOpen")
}

///|
test "parser understands public all visibility" {
  let interface = parse_interface("pub(all) struct Point {}\n")
  debug_inspect(interface.items[0].visibility, content="PublicAll")
}

///|
test "parser attaches docs to declaration" {
  let interface = parse_interface(
    (
      #|/// First line.
      #|/// Second line.
      #|pub fn documented() -> Unit
      #|,
    ),
  )
  inspect(interface.items[0].docs, content="First line.\nSecond line.")
}

///|
test "parser records declaration attributes" {
  let interface = parse_interface(
    (
      #|#deprecated("use replacement")
      #|pub fn old() -> Unit
      #|,
    ),
  )
  inspect(interface.items[0].attributes.length(), content="1")
  inspect(interface.items[0].attributes[0].name, content="deprecated")
}

///|
test "parser reads labeled optional parameters" {
  let interface = parse_interface(
    "pub fn find(query : String, limit? : Int) -> Int\n",
  )
  let parameters = interface.items[0].parameters
  debug_inspect(parameters[0].label, content="Some(\"query\")")
  inspect(parameters[0].type_repr, content="String")
  inspect(parameters[1].optional, content="true")
  inspect(parameters[1].type_repr, content="Int")
}

///|
test "parser reads type parameters and constraints" {
  let interface = parse_interface(
    "pub fn sort[T : Compare + Show](Array[T]) -> Array[T]\n",
  )
  let parameter = interface.items[0].type_params[0]
  inspect(parameter.name, content="T")
  debug_inspect(parameter.constraints, content="[\"Compare\", \"Show\"]")
}

///|
test "parser reads async and raises" {
  let interface = parse_interface(
    "pub async fn load(String) -> Bytes raise IOError\n",
  )
  let item = interface.items[0]
  inspect(item.async_, content="true")
  debug_inspect(item.error_type, content="Some(\"IOError\")")
}

///|
test "parser reads methods with owner" {
  let interface = parse_interface("pub fn Reader::read(Self, Int) -> Bytes\n")
  let item = interface.items[0]
  debug_inspect(item.kind, content="Method")
  debug_inspect(item.owner, content="Some(\"Reader\")")
  inspect(item.name, content="read")
}

///|
test "parser reads qualified methods" {
  let interface = parse_interface("pub fn @io.Reader::read(Self) -> Bytes\n")
  debug_inspect(interface.items[0].owner, content="Some(\"@io.Reader\")")
}

///|
test "parser reads type aliases" {
  let interface = parse_interface("pub type UserId = UInt64\n")
  let item = interface.items[0]
  debug_inspect(item.kind, content="TypeAlias")
  inspect(item.return_type, content="UInt64")
}

///|
test "parser reads abstract types" {
  let interface = parse_interface("pub type Handle[T]\n")
  let item = interface.items[0]
  debug_inspect(item.kind, content="Type")
  inspect(item.type_params.length(), content="1")
}

///|
test "parser reads struct fields" {
  let interface = parse_interface(
    (
      #|pub(all) struct User {
      #|  id : UInt64
      #|  mut name : String
      #|  email? : String
      #|}
      #|,
    ),
  )
  let fields = interface.items[0].fields
  inspect(fields.length(), content="3")
  inspect(fields[0].name, content="id")
  inspect(fields[1].mutable_, content="true")
  inspect(fields[2].optional, content="true")
}

///|
test "parser reads enum variants and payloads" {
  let interface = parse_interface(
    (
      #|pub(all) enum Result[T, E] {
      #|  Ok(T)
      #|  Err(E)
      #|}
      #|,
    ),
  )
  let item = interface.items[0]
  inspect(item.variants.length(), content="2")
  inspect(item.variants[0].name, content="Ok")
  debug_inspect(item.variants[0].payload, content="[\"T\"]")
}

///|
test "parser reads error payload" {
  let interface = parse_interface("pub error ParseError(String, Int)\n")
  debug_inspect(interface.items[0].kind, content="ErrorType")
  inspect(interface.items[0].return_type, content="String, Int")
}

///|
test "parser reads constants" {
  let interface = parse_interface("pub const VERSION : String = \"1.0\"\n")
  debug_inspect(interface.items[0].kind, content="Constant")
  inspect(interface.items[0].return_type, content="String")
}

///|
test "parser reads public let bindings" {
  let interface = parse_interface("pub let default_timeout : Int\n")
  debug_inspect(interface.items[0].kind, content="LetBinding")
  inspect(interface.items[0].name, content="default_timeout")
}

///|
test "parser reads trait methods" {
  let interface = parse_interface(
    (
      #|pub(open) trait Decoder[T] {
      #|  fn decode(Self, Bytes) -> T raise DecodeError
      #|  async fn decode_async(Self, Bytes) -> T
      #|}
      #|,
    ),
  )
  let trait_item = interface.items[0]
  inspect(trait_item.methods.length(), content="2")
  debug_inspect(trait_item.methods[0].kind, content="TraitMethod")
  inspect(trait_item.methods[1].async_, content="true")
}

///|
test "formatting differences normalize signature" {
  let compact = parse_interface("pub fn add(Int,Int)->Int\n")
  let spaced = parse_interface("pub   fn add( Int , Int ) -> Int\n")
  inspect(
    compact.items[0].raw_signature == spaced.items[0].raw_signature,
    content="true",
  )
}

///|
test "parser preserves source name" {
  let interface = parse_interface("pub type X\n", source_name="api.mbti")
  inspect(interface.source_name, content="api.mbti")
}

///|
test "parser recovers after unsupported declaration" {
  let interface = parse_interface(
    (
      #|impl Show for Hidden
      #|pub fn visible() -> Unit
      #|,
    ),
  )
  inspect(interface.items.length(), content="1")
  inspect(interface.diagnostics.length() > 0, content="true")
}

///|
test "malformed field produces diagnostic" {
  let interface = parse_interface(
    (
      #|pub(all) struct Broken {
      #|  field String
      #|}
      #|,
    ),
  )
  inspect(interface.diagnostics.length() > 0, content="true")
}

///|
test "empty interface parses" {
  let interface = parse_interface("")
  inspect(interface.items.length(), content="0")
  inspect(interface.package_name, content="")
}
