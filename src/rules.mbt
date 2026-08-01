///|
/// Public documentation for one compatibility rule.
pub(all) struct RuleInfo {
  code : String
  id : String
  default_severity : ChangeSeverity
  title : String
  explanation : String
  remediation : String
} derive(Debug, Eq)

///|
fn rule(
  code : String,
  id : String,
  severity : ChangeSeverity,
  title : String,
  explanation : String,
  remediation : String,
) -> RuleInfo {
  { code, id, default_severity: severity, title, explanation, remediation }
}

///|
/// Complete built-in rule catalog. Keeping rules as data allows the CLI,
/// documentation generator, and future IDE integrations to share wording.
pub fn built_in_rules() -> Array[RuleInfo] {
  [
    rule(
      "MC001",
      "package-renamed",
      Breaking,
      "Package renamed",
      "Consumers import a package by its declared name. Renaming it invalidates those imports.",
      "Keep the existing package name or publish the renamed package as a new major version.",
    ),
    rule(
      "MC002",
      "api-removed",
      Breaking,
      "Public API removed",
      "Downstream source that references the declaration no longer compiles.",
      "Restore the declaration, add a deprecated forwarding alias, or release a major version.",
    ),
    rule(
      "MC003",
      "api-added",
      Feature,
      "Public API added",
      "A new callable or type expands the package without invalidating existing calls.",
      "Document the API and release a minor version.",
    ),
    rule(
      "MC004",
      "api-kind-changed",
      Breaking,
      "Declaration kind changed",
      "A function, type, struct, enum, constant, or trait has different source-level behavior.",
      "Introduce the new declaration under a new name or release a major version.",
    ),
    rule(
      "MC005",
      "visibility-narrowed",
      Breaking,
      "Visibility narrowed",
      "Capabilities previously available to downstream packages are no longer accessible.",
      "Restore the former visibility or release a major version.",
    ),
    rule(
      "MC006",
      "visibility-widened",
      Feature,
      "Visibility widened",
      "Additional construction or extension capabilities became public.",
      "Describe the newly supported use case in the release notes.",
    ),
    rule(
      "MC101",
      "required-parameter-added",
      Breaking,
      "Required parameter added",
      "Every existing call site must provide an additional argument.",
      "Make the parameter optional, provide autofill behavior, or release a major version.",
    ),
    rule(
      "MC101",
      "optional-parameter-added",
      Feature,
      "Optional parameter added",
      "Existing calls remain valid while new calls may opt into additional behavior.",
      "Release a minor version and document the default behavior.",
    ),
    rule(
      "MC102",
      "parameter-removed",
      Breaking,
      "Parameter removed",
      "Existing calls still passing the argument no longer type-check.",
      "Retain and deprecate the parameter until the next major version.",
    ),
    rule(
      "MC103",
      "parameter-type-changed",
      Breaking,
      "Parameter type changed",
      "Values accepted by the previous signature may not satisfy the new type.",
      "Add an overload or conversion entry point and deprecate the old signature gradually.",
    ),
    rule(
      "MC104",
      "parameter-label-changed",
      Breaking,
      "Parameter label changed",
      "Labeled calls refer to the old source-level label.",
      "Preserve the old label or add a forwarding function.",
    ),
    rule(
      "MC105",
      "parameter-became-required",
      Breaking,
      "Optional parameter became required",
      "Call sites that omit the value can no longer compile.",
      "Keep a default or autofill strategy through the current major series.",
    ),
    rule(
      "MC106",
      "parameter-became-optional",
      Feature,
      "Required parameter became optional",
      "The accepted call surface widened while old calls remain valid.",
      "Document the behavior used when the argument is omitted.",
    ),
    rule(
      "MC107",
      "return-type-changed",
      Breaking,
      "Return type changed",
      "Assignments, pattern matches, and chained calls may expect the previous type.",
      "Create a new function or provide an explicit conversion path.",
    ),
    rule(
      "MC108",
      "error-type-changed",
      Breaking,
      "Raised error contract changed",
      "Callers may handle or propagate the former error set explicitly.",
      "Keep the old error wrapper or publish the change in a major release.",
    ),
    rule(
      "MC109",
      "async-changed",
      Breaking,
      "Async contract changed",
      "Synchronous and asynchronous calls have different calling conventions.",
      "Add a separate async or sync entry point instead of replacing the existing one.",
    ),
    rule(
      "MC201",
      "type-parameter-added",
      Breaking,
      "Type parameter added",
      "Explicit type applications and implementations need a different arity.",
      "Introduce a new generic type or retain a non-generic compatibility alias.",
    ),
    rule(
      "MC202",
      "type-parameter-removed",
      Breaking,
      "Type parameter removed",
      "Explicit type applications still supplying the parameter become invalid.",
      "Retain a compatibility alias until the next major version.",
    ),
    rule(
      "MC203",
      "type-constraint-added",
      Breaking,
      "Type constraint added",
      "Some previously accepted type arguments do not implement the new constraint.",
      "Use an unconstrained wrapper or defer the constraint to a new API.",
    ),
    rule(
      "MC204",
      "type-constraint-removed",
      Feature,
      "Type constraint removed",
      "The API now accepts a wider set of type arguments.",
      "Release a minor version and add tests for the widened contract.",
    ),
    rule(
      "MC205",
      "public-type-changed",
      Breaking,
      "Public value or alias type changed",
      "Downstream code compiled against the former type contract may fail.",
      "Add a new declaration or ship the type change in a major release.",
    ),
    rule(
      "MC301",
      "required-field-added",
      Breaking,
      "Required constructible field added",
      "Downstream struct literals must initialize the new field.",
      "Make the field optional, keep construction abstract, or release a major version.",
    ),
    rule(
      "MC301",
      "field-added",
      Feature,
      "Public field added",
      "The visible data surface expanded without requiring existing construction sites to change.",
      "Release a minor version and document field invariants.",
    ),
    rule(
      "MC302",
      "field-removed",
      Breaking,
      "Public field removed",
      "Reads, updates, and patterns naming the field no longer compile.",
      "Deprecate accessors first or release a major version.",
    ),
    rule(
      "MC303",
      "field-type-changed",
      Breaking,
      "Field type changed",
      "Construction and field access may rely on the previous type.",
      "Add a new field or migrate through accessor functions.",
    ),
    rule(
      "MC304",
      "field-mutability-changed",
      Breaking,
      "Field mutability changed",
      "Making a field immutable invalidates downstream assignments.",
      "Provide a setter or defer immutability to a major release.",
    ),
    rule(
      "MC305",
      "field-visibility-changed",
      Breaking,
      "Field visibility changed",
      "Narrower visibility prevents downstream construction or access.",
      "Restore visibility or provide public accessors.",
    ),
    rule(
      "MC401",
      "variant-added",
      Breaking,
      "Enum variant added",
      "Exhaustive downstream matches must add a new case.",
      "Release a major version or design consumers around an open representation.",
    ),
    rule(
      "MC402",
      "variant-removed",
      Breaking,
      "Enum variant removed",
      "Constructors and patterns naming the variant no longer exist.",
      "Deprecate the variant before removal in a major release.",
    ),
    rule(
      "MC403",
      "variant-payload-changed",
      Breaking,
      "Enum payload changed",
      "Construction and pattern destructuring use the previous payload shape.",
      "Add a new variant or release the payload change as a major version.",
    ),
    rule(
      "MC501",
      "trait-method-added",
      Breaking,
      "Required trait method added",
      "Every downstream trait implementation must implement the new method.",
      "Provide a default implementation when possible or release a major version.",
    ),
    rule(
      "MC502",
      "trait-method-removed",
      Breaking,
      "Trait method removed",
      "Generic callers using the trait method no longer compile.",
      "Deprecate the method and retain it until the next major version.",
    ),
    rule(
      "MC503",
      "trait-method-changed",
      Breaking,
      "Trait method contract changed",
      "Implementations and generic callers must adopt the new signature.",
      "Introduce a second method or release a major version.",
    ),
    rule(
      "MC601",
      "deprecation-added",
      Patch,
      "Deprecation added",
      "The declaration still works but consumers should begin migration.",
      "Include the replacement API in the deprecation message.",
    ),
    rule(
      "MC602",
      "deprecation-removed",
      Patch,
      "Deprecation removed",
      "The declaration is supported again without a compiler warning.",
      "Explain the renewed support in release notes.",
    ),
    rule(
      "MC603",
      "documentation-changed",
      Informational,
      "Documentation changed",
      "Documentation changes do not alter the parsed type contract.",
      "Review examples and behavior notes for semantic changes the type system cannot detect.",
    ),
    rule(
      "MC701",
      "import-added",
      Informational,
      "Interface import added",
      "The generated interface now refers to another package.",
      "Confirm the dependency is declared and licensed appropriately.",
    ),
    rule(
      "MC702",
      "import-removed",
      Informational,
      "Interface import removed",
      "The generated interface no longer exposes types from the imported package.",
      "Confirm the removal was intentional.",
    ),
  ]
}

///|
pub fn find_rule(query : String) -> RuleInfo? {
  for info in built_in_rules() {
    if info.code == query || info.id == query {
      return Some(info)
    }
  }
  None
}

///|
pub fn render_rule(info : RuleInfo) -> String {
  "\{info.code} \{info.id} [\{info.default_severity.label()}]\n" +
  "\{info.title}\n\n" +
  "\{info.explanation}\n\n" +
  "Remediation: \{info.remediation}\n"
}
