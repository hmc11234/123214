///|
/// Impact level assigned to a public API change.
pub(all) enum ChangeSeverity {
  Breaking
  Feature
  Patch
  Informational
} derive(Show, Debug, Eq)

///|
/// Fine-grained reason for a compatibility result.
pub(all) enum ChangeKind {
  PackageRenamed
  ApiRemoved
  ApiAdded
  ApiKindChanged
  VisibilityNarrowed
  VisibilityWidened
  ParameterAdded
  ParameterRemoved
  ParameterTypeChanged
  ParameterLabelChanged
  ParameterBecameRequired
  ParameterBecameOptional
  ReturnTypeChanged
  ErrorTypeChanged
  AsyncChanged
  TypeParameterAdded
  TypeParameterRemoved
  TypeConstraintAdded
  TypeConstraintRemoved
  AliasTargetChanged
  FieldAdded
  FieldRemoved
  FieldTypeChanged
  FieldMutabilityChanged
  FieldVisibilityChanged
  VariantAdded
  VariantRemoved
  VariantPayloadChanged
  TraitMethodAdded
  TraitMethodRemoved
  TraitMethodChanged
  DeprecationAdded
  DeprecationRemoved
  DocumentationChanged
  ImportAdded
  ImportRemoved
} derive(Show, Debug, Eq)

///|
pub(all) struct CompatibilityChange {
  severity : ChangeSeverity
  kind : ChangeKind
  symbol : String
  message : String
  old_signature : String?
  new_signature : String?
  old_span : SourceSpan?
  new_span : SourceSpan?
  rule : String
} derive(Debug, Eq)

///|
pub(all) enum VersionBump {
  None
  Patch
  Minor
  Major
} derive(Show, Debug, Eq)

///|
pub(all) struct CompatibilitySummary {
  breaking : Int
  feature : Int
  patch : Int
  informational : Int
  suggested_bump : VersionBump
} derive(Debug, Eq)

///|
pub(all) struct CompatibilityReport {
  old_package : String
  new_package : String
  old_source : String
  new_source : String
  changes : Array[CompatibilityChange]
  summary : CompatibilitySummary
  old_diagnostics : Array[Diagnostic]
  new_diagnostics : Array[Diagnostic]
} derive(Debug, Eq)

///|
pub fn ChangeSeverity::rank(self : ChangeSeverity) -> Int {
  match self {
    Informational => 0
    Patch => 1
    Feature => 2
    Breaking => 3
  }
}

///|
pub fn ChangeSeverity::label(self : ChangeSeverity) -> String {
  match self {
    Breaking => "breaking"
    Feature => "feature"
    Patch => "patch"
    Informational => "info"
  }
}

///|
pub fn VersionBump::label(self : VersionBump) -> String {
  match self {
    None => "none"
    Patch => "patch"
    Minor => "minor"
    Major => "major"
  }
}

///|
pub fn ChangeKind::code(self : ChangeKind) -> String {
  match self {
    PackageRenamed => "MC001"
    ApiRemoved => "MC002"
    ApiAdded => "MC003"
    ApiKindChanged => "MC004"
    VisibilityNarrowed => "MC005"
    VisibilityWidened => "MC006"
    ParameterAdded => "MC101"
    ParameterRemoved => "MC102"
    ParameterTypeChanged => "MC103"
    ParameterLabelChanged => "MC104"
    ParameterBecameRequired => "MC105"
    ParameterBecameOptional => "MC106"
    ReturnTypeChanged => "MC107"
    ErrorTypeChanged => "MC108"
    AsyncChanged => "MC109"
    TypeParameterAdded => "MC201"
    TypeParameterRemoved => "MC202"
    TypeConstraintAdded => "MC203"
    TypeConstraintRemoved => "MC204"
    AliasTargetChanged => "MC205"
    FieldAdded => "MC301"
    FieldRemoved => "MC302"
    FieldTypeChanged => "MC303"
    FieldMutabilityChanged => "MC304"
    FieldVisibilityChanged => "MC305"
    VariantAdded => "MC401"
    VariantRemoved => "MC402"
    VariantPayloadChanged => "MC403"
    TraitMethodAdded => "MC501"
    TraitMethodRemoved => "MC502"
    TraitMethodChanged => "MC503"
    DeprecationAdded => "MC601"
    DeprecationRemoved => "MC602"
    DocumentationChanged => "MC603"
    ImportAdded => "MC701"
    ImportRemoved => "MC702"
  }
}

///|
pub fn summarize_changes(
  changes : Array[CompatibilityChange],
) -> CompatibilitySummary {
  let mut breaking = 0
  let mut feature = 0
  let mut patch = 0
  let mut informational = 0
  for change in changes {
    match change.severity {
      Breaking => breaking = breaking + 1
      Feature => feature = feature + 1
      Patch => patch = patch + 1
      Informational => informational = informational + 1
    }
  }
  let suggested_bump = if breaking > 0 {
    Major
  } else if feature > 0 {
    Minor
  } else if patch > 0 || informational > 0 {
    Patch
  } else {
    None
  }
  { breaking, feature, patch, informational, suggested_bump }
}
