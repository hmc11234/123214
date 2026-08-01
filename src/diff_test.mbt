///|
fn has_change(report : CompatibilityReport, kind : ChangeKind) -> Bool {
  for change in report.changes {
    if change.kind == kind { return true }
  }
  false
}

///|
fn first_change(report : CompatibilityReport, kind : ChangeKind) -> CompatibilityChange? {
  for change in report.changes {
    if change.kind == kind { return Some(change) }
  }
  None
}

///|
test "identical interfaces have no changes" {
  let source = "package \"demo\"\npub fn add(Int, Int) -> Int\n"
  let report = compare_text(source, source)
  inspect(report.changes.length(), content="0")
  inspect(report.summary.suggested_bump == None, content="true")
}

///|
test "formatting-only changes are ignored" {
  let report = compare_text(
    "pub fn add(Int,Int)->Int\n",
    "pub   fn add( Int, Int ) -> Int\n",
  )
  inspect(report.changes.length(), content="0")
}

///|
test "package rename is breaking" {
  let report = compare_text(
    "package \"old/name\"\npub fn x() -> Unit\n",
    "package \"new/name\"\npub fn x() -> Unit\n",
  )
  inspect(has_change(report, PackageRenamed), content="true")
  inspect(report.summary.breaking, content="1")
}

///|
test "removed function is breaking" {
  let report = compare_text("pub fn removed() -> Unit\n", "")
  inspect(has_change(report, ApiRemoved), content="true")
  inspect(report.summary.suggested_bump == Major, content="true")
}

///|
test "added function is a feature" {
  let report = compare_text("", "pub fn added() -> Unit\n")
  inspect(has_change(report, ApiAdded), content="true")
  inspect(report.summary.suggested_bump == Minor, content="true")
}

///|
test "declaration kind change is breaking" {
  let report = compare_text("pub type Value\n", "pub struct Value {}\n")
  inspect(has_change(report, ApiKindChanged), content="true")
}

///|
test "visibility narrowing is breaking" {
  let report = compare_text(
    "pub(all) struct Value {}\n",
    "pub struct Value {}\n",
  )
  inspect(has_change(report, VisibilityNarrowed), content="true")
}

///|
test "visibility widening is a feature" {
  let report = compare_text(
    "pub struct Value {}\n",
    "pub(all) struct Value {}\n",
  )
  inspect(has_change(report, VisibilityWidened), content="true")
}

///|
test "required parameter addition is breaking" {
  let report = compare_text(
    "pub fn search(String) -> Bool\n",
    "pub fn search(String, Int) -> Bool\n",
  )
  inspect(has_change(report, ParameterAdded), content="true")
  inspect(report.summary.breaking, content="1")
}

///|
test "optional parameter addition is compatible feature" {
  let report = compare_text(
    "pub fn search(String) -> Bool\n",
    "pub fn search(String, limit? : Int) -> Bool\n",
  )
  inspect(has_change(report, ParameterAdded), content="true")
  inspect(report.summary.feature, content="1")
  inspect(report.summary.breaking, content="0")
}

///|
test "parameter removal is breaking" {
  let report = compare_text(
    "pub fn add(Int, Int) -> Int\n",
    "pub fn add(Int) -> Int\n",
  )
  inspect(has_change(report, ParameterRemoved), content="true")
}

///|
test "parameter type change is breaking" {
  let report = compare_text(
    "pub fn parse(String) -> Int\n",
    "pub fn parse(Bytes) -> Int\n",
  )
  inspect(has_change(report, ParameterTypeChanged), content="true")
}

///|
test "parameter label change is breaking" {
  let report = compare_text(
    "pub fn find(query : String) -> Bool\n",
    "pub fn find(pattern : String) -> Bool\n",
  )
  inspect(has_change(report, ParameterLabelChanged), content="true")
}

///|
test "optional parameter becoming required is breaking" {
  let report = compare_text(
    "pub fn find(limit? : Int) -> Bool\n",
    "pub fn find(limit : Int) -> Bool\n",
  )
  inspect(has_change(report, ParameterBecameRequired), content="true")
}

///|
test "required parameter becoming optional is feature" {
  let report = compare_text(
    "pub fn find(limit : Int) -> Bool\n",
    "pub fn find(limit? : Int) -> Bool\n",
  )
  inspect(has_change(report, ParameterBecameOptional), content="true")
  inspect(report.summary.feature, content="1")
}

///|
test "return type change is breaking" {
  let report = compare_text(
    "pub fn size() -> Int\n",
    "pub fn size() -> UInt\n",
  )
  inspect(has_change(report, ReturnTypeChanged), content="true")
}

///|
test "error type change is breaking" {
  let report = compare_text(
    "pub fn load() -> Bytes raise IOError\n",
    "pub fn load() -> Bytes raise LoadError\n",
  )
  inspect(has_change(report, ErrorTypeChanged), content="true")
}

///|
test "making function async is breaking" {
  let report = compare_text(
    "pub fn load() -> Bytes\n",
    "pub async fn load() -> Bytes\n",
  )
  inspect(has_change(report, AsyncChanged), content="true")
}

///|
test "adding type parameter is breaking" {
  let report = compare_text(
    "pub type Box\n",
    "pub type Box[T]\n",
  )
  inspect(has_change(report, TypeParameterAdded), content="true")
}

///|
test "removing type parameter is breaking" {
  let report = compare_text(
    "pub type Box[T]\n",
    "pub type Box\n",
  )
  inspect(has_change(report, TypeParameterRemoved), content="true")
}

///|
test "adding generic constraint is breaking" {
  let report = compare_text(
    "pub fn show[T](T) -> String\n",
    "pub fn show[T : Show](T) -> String\n",
  )
  inspect(has_change(report, TypeConstraintAdded), content="true")
}

///|
test "removing generic constraint is feature" {
  let report = compare_text(
    "pub fn show[T : Show](T) -> String\n",
    "pub fn show[T](T) -> String\n",
  )
  inspect(has_change(report, TypeConstraintRemoved), content="true")
  inspect(report.summary.feature, content="1")
}

///|
test "alias target change is breaking" {
  let report = compare_text(
    "pub type UserId = UInt64\n",
    "pub type UserId = String\n",
  )
  inspect(has_change(report, AliasTargetChanged), content="true")
}

///|
test "field removal is breaking" {
  let old_source = "pub(all) struct User {\n id : Int\n name : String\n}\n"
  let new_source = "pub(all) struct User {\n id : Int\n}\n"
  let report = compare_text(old_source, new_source)
  inspect(has_change(report, FieldRemoved), content="true")
}

///|
test "required field addition to public-all struct is breaking" {
  let old_source = "pub(all) struct User {\n id : Int\n}\n"
  let new_source = "pub(all) struct User {\n id : Int\n name : String\n}\n"
  let report = compare_text(old_source, new_source)
  inspect(has_change(report, FieldAdded), content="true")
  inspect(report.summary.breaking, content="1")
}

///|
test "optional field addition is compatible feature" {
  let old_source = "pub(all) struct User {\n id : Int\n}\n"
  let new_source = "pub(all) struct User {\n id : Int\n name? : String\n}\n"
  let report = compare_text(old_source, new_source)
  inspect(has_change(report, FieldAdded), content="true")
  inspect(report.summary.feature, content="1")
}

///|
test "field type change is breaking" {
  let old_source = "pub(all) struct User {\n id : Int\n}\n"
  let new_source = "pub(all) struct User {\n id : String\n}\n"
  let report = compare_text(old_source, new_source)
  inspect(has_change(report, FieldTypeChanged), content="true")
}

///|
test "making mutable field immutable is breaking" {
  let old_source = "pub(all) struct User {\n mut name : String\n}\n"
  let new_source = "pub(all) struct User {\n name : String\n}\n"
  let report = compare_text(old_source, new_source)
  inspect(has_change(report, FieldMutabilityChanged), content="true")
  inspect(report.summary.breaking, content="1")
}

///|
test "making field mutable is feature" {
  let old_source = "pub(all) struct User {\n name : String\n}\n"
  let new_source = "pub(all) struct User {\n mut name : String\n}\n"
  let report = compare_text(old_source, new_source)
  inspect(has_change(report, FieldMutabilityChanged), content="true")
  inspect(report.summary.feature, content="1")
}

///|
test "enum variant removal is breaking" {
  let old_source = "pub(all) enum State {\n Ready\n Closed\n}\n"
  let new_source = "pub(all) enum State {\n Ready\n}\n"
  let report = compare_text(old_source, new_source)
  inspect(has_change(report, VariantRemoved), content="true")
}

///|
test "enum variant addition is breaking for exhaustive matches" {
  let old_source = "pub(all) enum State {\n Ready\n}\n"
  let new_source = "pub(all) enum State {\n Ready\n Closed\n}\n"
  let report = compare_text(old_source, new_source)
  inspect(has_change(report, VariantAdded), content="true")
  inspect(report.summary.suggested_bump == Major, content="true")
}

///|
test "enum payload change is breaking" {
  let report = compare_text(
    "pub(all) enum Value {\n Text(String)\n}\n",
    "pub(all) enum Value {\n Text(Bytes)\n}\n",
  )
  inspect(has_change(report, VariantPayloadChanged), content="true")
}

///|
test "trait method addition is breaking for implementors" {
  let old_source = "pub(open) trait Reader {\n fn read(Self) -> Bytes\n}\n"
  let new_source = (
    #|pub(open) trait Reader {
    #| fn read(Self) -> Bytes
    #| fn close(Self) -> Unit
    #|}
  )
  let report = compare_text(old_source, new_source)
  inspect(has_change(report, TraitMethodAdded), content="true")
}

///|
test "trait method removal is breaking for callers" {
  let old_source = (
    #|pub(open) trait Reader {
    #| fn read(Self) -> Bytes
    #| fn close(Self) -> Unit
    #|}
  )
  let new_source = "pub(open) trait Reader {\n fn read(Self) -> Bytes\n}\n"
  let report = compare_text(old_source, new_source)
  inspect(has_change(report, TraitMethodRemoved), content="true")
}

///|
test "trait method signature change is reported" {
  let report = compare_text(
    "pub(open) trait Reader {\n fn read(Self) -> Bytes\n}\n",
    "pub(open) trait Reader {\n fn read(Self) -> String\n}\n",
  )
  inspect(has_change(report, TraitMethodChanged), content="true")
}

///|
test "adding deprecation is patch impact" {
  let report = compare_text(
    "pub fn old() -> Unit\n",
    "#deprecated(\"use next\")\npub fn old() -> Unit\n",
  )
  inspect(has_change(report, DeprecationAdded), content="true")
  inspect(report.summary.patch, content="1")
}

///|
test "documentation change is informational" {
  let report = compare_text(
    "/// old docs\npub fn run() -> Unit\n",
    "/// better docs\npub fn run() -> Unit\n",
  )
  inspect(has_change(report, DocumentationChanged), content="true")
  inspect(report.summary.informational, content="1")
}

///|
test "import changes are informational" {
  let old_source = "import { \"old/pkg\" }\npub fn run() -> Unit\n"
  let new_source = "import { \"new/pkg\" }\npub fn run() -> Unit\n"
  let report = compare_text(old_source, new_source)
  inspect(has_change(report, ImportRemoved), content="true")
  inspect(has_change(report, ImportAdded), content="true")
}

///|
test "report preserves input names" {
  let report = compare_text("", "", old_name="v1.mbti", new_name="v2.mbti")
  inspect(report.old_source, content="v1.mbti")
  inspect(report.new_source, content="v2.mbti")
}

///|
test "summary counts mixed changes" {
  let report = compare_text(
    "pub fn removed() -> Unit\n",
    "pub fn added() -> Unit\n",
  )
  inspect(report.summary.breaking, content="1")
  inspect(report.summary.feature, content="1")
  inspect(report.summary.suggested_bump == Major, content="true")
}

///|
test "change carries rule and symbol" {
  let report = compare_text("pub fn x() -> Int\n", "pub fn x() -> String\n")
  guard first_change(report, ReturnTypeChanged) is Some(change) else {
    fail("missing return type change")
  }
  inspect(change.rule, content="return-type-changed")
  inspect(change.symbol, content="x")
}
