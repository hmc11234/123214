///|
/// Core semantic model used by the parser and compatibility engine.
pub(all) enum ApiKind {
  Function
  Constant
  LetBinding
  Type
  TypeAlias
  Struct
  Enum
  ErrorType
  Trait
  TraitMethod
  Method
  Unknown
} derive(Debug, Eq)

///|
pub(all) enum Visibility {
  Public
  PublicOpen
  PublicAll
  Private
} derive(Debug, Eq)

///|
/// Stable, user-facing declaration category used in diagnostics.
pub fn ApiKind::label(self : ApiKind) -> String {
  match self {
    Function => "function"
    Constant => "constant"
    LetBinding => "let binding"
    Type => "type"
    TypeAlias => "type alias"
    Struct => "struct"
    Enum => "enum"
    ErrorType => "error type"
    Trait => "trait"
    TraitMethod => "trait method"
    Method => "method"
    Unknown => "unknown declaration"
  }
}

///|
/// Stable visibility spelling used in compatibility messages.
pub fn Visibility::label(self : Visibility) -> String {
  match self {
    Public => "pub"
    PublicOpen => "pub(open)"
    PublicAll => "pub(all)"
    Private => "private"
  }
}

///|
pub(all) struct SourceSpan {
  start : Int
  end : Int
  line : Int
  column : Int
} derive(Debug, Eq)

///|
pub(all) struct TypeParameter {
  name : String
  constraints : Array[String]
} derive(Debug, Eq)

///|
pub(all) struct Parameter {
  label : String?
  name : String?
  type_repr : String
  optional : Bool
  autofill : Bool
} derive(Debug, Eq)

///|
pub(all) struct Field {
  name : String
  type_repr : String
  mutable_ : Bool
  visibility : Visibility
  optional : Bool
} derive(Debug, Eq)

///|
pub(all) struct Variant {
  name : String
  payload : Array[String]
} derive(Debug, Eq)

///|
pub(all) struct Attribute {
  name : String
  arguments : String
} derive(Debug, Eq)

///|
pub(all) struct ApiItem {
  mut kind : ApiKind
  visibility : Visibility
  name : String
  owner : String?
  mut type_params : Array[TypeParameter]
  parameters : Array[Parameter]
  mut return_type : String
  error_type : String?
  async_ : Bool
  mut fields : Array[Field]
  mut variants : Array[Variant]
  mut methods : Array[ApiItem]
  attributes : Array[Attribute]
  mut raw_signature : String
  docs : String
  span : SourceSpan
} derive(Debug, Eq)

///|
pub(all) struct PackageInterface {
  package_name : String
  imports : Array[String]
  items : Array[ApiItem]
  source_name : String
  diagnostics : Array[Diagnostic]
} derive(Debug, Eq)

///|
pub(all) enum DiagnosticLevel {
  Info
  Warning
  Error
} derive(Debug, Eq)

///|
pub(all) struct Diagnostic {
  level : DiagnosticLevel
  code : String
  message : String
  span : SourceSpan?
} derive(Debug, Eq)

///|
pub fn SourceSpan::unknown() -> SourceSpan {
  { start: 0, end: 0, line: 1, column: 1 }
}

///|
pub fn PackageInterface::empty(source_name : String) -> PackageInterface {
  { package_name: "", imports: [], items: [], source_name, diagnostics: [] }
}
