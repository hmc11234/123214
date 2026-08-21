///|
fn item_symbol(item : ApiItem) -> String {
  match item.owner {
    Some(owner) => owner + "::" + item.name
    None => item.name
  }
}

///|
fn same_identity(old : ApiItem, new_ : ApiItem) -> Bool {
  item_symbol(old) == item_symbol(new_)
}

///|
fn visibility_rank(visibility : Visibility) -> Int {
  match visibility {
    Private => 0
    Public => 1
    PublicOpen => 2
    PublicAll => 3
  }
}

///|
fn has_attribute(item : ApiItem, name : String) -> Bool {
  for attribute in item.attributes {
    if attribute.name == name {
      return true
    }
  }
  false
}

///|
fn string_array_contains(values : Array[String], target : String) -> Bool {
  for value in values {
    if value == target {
      return true
    }
  }
  false
}

///|
fn make_change(
  severity : ChangeSeverity,
  kind : ChangeKind,
  symbol : String,
  message : String,
  old_item : ApiItem?,
  new_item : ApiItem?,
  rule : String,
) -> CompatibilityChange {
  {
    severity,
    kind,
    symbol,
    message,
    old_signature: old_item.map(item => item.raw_signature),
    new_signature: new_item.map(item => item.raw_signature),
    old_span: old_item.map(item => item.span),
    new_span: new_item.map(item => item.span),
    rule,
  }
}

///|
fn compare_visibility(
  old : ApiItem,
  new_ : ApiItem,
  changes : Array[CompatibilityChange],
) -> Unit {
  let old_rank = visibility_rank(old.visibility)
  let new_rank = visibility_rank(new_.visibility)
  if new_rank < old_rank {
    changes.push(
      make_change(
        Breaking,
        VisibilityNarrowed,
        item_symbol(old),
        "visibility narrowed from \{old.visibility.label()} to \{new_.visibility.label()}",
        Some(old),
        Some(new_),
        "visibility-narrowed",
      ),
    )
  } else if new_rank > old_rank {
    changes.push(
      make_change(
        Feature,
        VisibilityWidened,
        item_symbol(old),
        "visibility widened from \{old.visibility.label()} to \{new_.visibility.label()}",
        Some(old),
        Some(new_),
        "visibility-widened",
      ),
    )
  }
}

///|
fn compare_type_parameters(
  old : ApiItem,
  new_ : ApiItem,
  changes : Array[CompatibilityChange],
) -> Unit {
  let shared = if old.type_params.length() < new_.type_params.length() {
    old.type_params.length()
  } else {
    new_.type_params.length()
  }
  if old.type_params.length() > new_.type_params.length() {
    let mut i = shared
    while i < old.type_params.length() {
      changes.push(
        make_change(
          Breaking,
          TypeParameterRemoved,
          item_symbol(old),
          "type parameter removed: " + old.type_params[i].name,
          Some(old),
          Some(new_),
          "type-parameter-removed",
        ),
      )
      i = i + 1
    }
  } else if old.type_params.length() < new_.type_params.length() {
    let mut i = shared
    while i < new_.type_params.length() {
      changes.push(
        make_change(
          Breaking,
          TypeParameterAdded,
          item_symbol(old),
          "type parameter added: " + new_.type_params[i].name,
          Some(old),
          Some(new_),
          "type-parameter-added",
        ),
      )
      i = i + 1
    }
  }
  let mut i = 0
  while i < shared {
    let old_param = old.type_params[i]
    let new_param = new_.type_params[i]
    for constraint in new_param.constraints {
      if !string_array_contains(old_param.constraints, constraint) {
        changes.push(
          make_change(
            Breaking,
            TypeConstraintAdded,
            item_symbol(old),
            "constraint added to \{new_param.name}: \{constraint}",
            Some(old),
            Some(new_),
            "type-constraint-added",
          ),
        )
      }
    }
    for constraint in old_param.constraints {
      if !string_array_contains(new_param.constraints, constraint) {
        changes.push(
          make_change(
            Feature,
            TypeConstraintRemoved,
            item_symbol(old),
            "constraint removed from \{old_param.name}: \{constraint}",
            Some(old),
            Some(new_),
            "type-constraint-removed",
          ),
        )
      }
    }
    i = i + 1
  }
}

///|
fn parameter_display(parameter : Parameter, index : Int) -> String {
  match parameter.label {
    Some(label) => "parameter '" + label + "'"
    None => "parameter #\{index + 1}"
  }
}

///|
fn compare_shared_parameter(
  old_item : ApiItem,
  new_item : ApiItem,
  index : Int,
  changes : Array[CompatibilityChange],
) -> Unit {
  let old = old_item.parameters[index]
  let new_ = new_item.parameters[index]
  let display = parameter_display(old, index)
  if old.label != new_.label {
    changes.push(
      make_change(
        Breaking,
        ParameterLabelChanged,
        item_symbol(old_item),
        "\{display} label changed",
        Some(old_item),
        Some(new_item),
        "parameter-label-changed",
      ),
    )
  }
  if old.type_repr != new_.type_repr {
    changes.push(
      make_change(
        Breaking,
        ParameterTypeChanged,
        item_symbol(old_item),
        "\{display} type changed from \{old.type_repr} to \{new_.type_repr}",
        Some(old_item),
        Some(new_item),
        "parameter-type-changed",
      ),
    )
  }
  if old.optional && !new_.optional {
    changes.push(
      make_change(
        Breaking,
        ParameterBecameRequired,
        item_symbol(old_item),
        "\{display} became required",
        Some(old_item),
        Some(new_item),
        "parameter-became-required",
      ),
    )
  } else if !old.optional && new_.optional {
    changes.push(
      make_change(
        Feature,
        ParameterBecameOptional,
        item_symbol(old_item),
        "\{display} became optional",
        Some(old_item),
        Some(new_item),
        "parameter-became-optional",
      ),
    )
  }
  if old.autofill != new_.autofill {
    changes.push(
      make_change(
        if new_.autofill {
          Feature
        } else {
          Breaking
        },
        if new_.autofill {
          ParameterBecameOptional
        } else {
          ParameterBecameRequired
        },
        item_symbol(old_item),
        "\{display} autofill behavior changed",
        Some(old_item),
        Some(new_item),
        "parameter-autofill-changed",
      ),
    )
  }
}

///|
fn compare_parameters(
  old : ApiItem,
  new_ : ApiItem,
  changes : Array[CompatibilityChange],
) -> Unit {
  let shared = if old.parameters.length() < new_.parameters.length() {
    old.parameters.length()
  } else {
    new_.parameters.length()
  }
  let mut i = 0
  while i < shared {
    compare_shared_parameter(old, new_, i, changes)
    i = i + 1
  }
  while i < old.parameters.length() {
    changes.push(
      make_change(
        Breaking,
        ParameterRemoved,
        item_symbol(old),
        parameter_display(old.parameters[i], i) + " was removed",
        Some(old),
        Some(new_),
        "parameter-removed",
      ),
    )
    i = i + 1
  }
  while i < new_.parameters.length() {
    let parameter = new_.parameters[i]
    let optional_parameter = parameter.optional || parameter.autofill
    let suffix = if optional_parameter {
      " as optional"
    } else {
      " as required"
    }
    changes.push(
      make_change(
        if optional_parameter {
          Feature
        } else {
          Breaking
        },
        ParameterAdded,
        item_symbol(old),
        parameter_display(parameter, i) + " was added" + suffix,
        Some(old),
        Some(new_),
        if optional_parameter {
          "optional-parameter-added"
        } else {
          "required-parameter-added"
        },
      ),
    )
    i = i + 1
  }
}

///|
fn compare_callable(
  old : ApiItem,
  new_ : ApiItem,
  changes : Array[CompatibilityChange],
) -> Unit {
  compare_parameters(old, new_, changes)
  if old.return_type != new_.return_type {
    changes.push(
      make_change(
        Breaking,
        ReturnTypeChanged,
        item_symbol(old),
        "return type changed from \{old.return_type} to \{new_.return_type}",
        Some(old),
        Some(new_),
        "return-type-changed",
      ),
    )
  }
  if old.error_type != new_.error_type {
    changes.push(
      make_change(
        Breaking,
        ErrorTypeChanged,
        item_symbol(old),
        "raised error type changed",
        Some(old),
        Some(new_),
        "error-type-changed",
      ),
    )
  }
  if old.async_ != new_.async_ {
    changes.push(
      make_change(
        Breaking,
        AsyncChanged,
        item_symbol(old),
        if new_.async_ {
          "function became async"
        } else {
          "function is no longer async"
        },
        Some(old),
        Some(new_),
        "async-changed",
      ),
    )
  }
}

///|
fn find_field(fields : Array[Field], name : String) -> Field? {
  for field in fields {
    if field.name == name {
      return Some(field)
    }
  }
  None
}

///|
fn compare_field(
  old_item : ApiItem,
  new_item : ApiItem,
  old : Field,
  new_ : Field,
  changes : Array[CompatibilityChange],
) -> Unit {
  let symbol = item_symbol(old_item) + "." + old.name
  if old.type_repr != new_.type_repr {
    changes.push(
      make_change(
        Breaking,
        FieldTypeChanged,
        symbol,
        "field type changed from \{old.type_repr} to \{new_.type_repr}",
        Some(old_item),
        Some(new_item),
        "field-type-changed",
      ),
    )
  }
  if old.mutable_ != new_.mutable_ {
    changes.push(
      make_change(
        if new_.mutable_ {
          Feature
        } else {
          Breaking
        },
        FieldMutabilityChanged,
        symbol,
        if new_.mutable_ {
          "field became mutable"
        } else {
          "field became immutable"
        },
        Some(old_item),
        Some(new_item),
        "field-mutability-changed",
      ),
    )
  }
  if old.visibility != new_.visibility {
    changes.push(
      make_change(
        if visibility_rank(new_.visibility) < visibility_rank(old.visibility) {
          Breaking
        } else {
          Feature
        },
        FieldVisibilityChanged,
        symbol,
        "field visibility changed",
        Some(old_item),
        Some(new_item),
        "field-visibility-changed",
      ),
    )
  }
  if old.optional && !new_.optional {
    changes.push(
      make_change(
        Breaking,
        FieldTypeChanged,
        symbol,
        "optional field became required",
        Some(old_item),
        Some(new_item),
        "field-became-required",
      ),
    )
  }
}

///|
fn compare_struct(
  old : ApiItem,
  new_ : ApiItem,
  changes : Array[CompatibilityChange],
) -> Unit {
  for old_field in old.fields {
    match find_field(new_.fields, old_field.name) {
      Some(new_field) => compare_field(old, new_, old_field, new_field, changes)
      None =>
        changes.push(
          make_change(
            Breaking,
            FieldRemoved,
            item_symbol(old) + "." + old_field.name,
            "public field removed",
            Some(old),
            Some(new_),
            "field-removed",
          ),
        )
    }
  }
  for new_field in new_.fields {
    if find_field(old.fields, new_field.name) is None {
      let construction_break = old.visibility == PublicAll &&
        !new_field.optional
      changes.push(
        make_change(
          if construction_break {
            Breaking
          } else {
            Feature
          },
          FieldAdded,
          item_symbol(new_) + "." + new_field.name,
          if construction_break {
            "required field added to constructible public struct"
          } else {
            "public field added"
          },
          Some(old),
          Some(new_),
          if construction_break {
            "required-field-added"
          } else {
            "field-added"
          },
        ),
      )
    }
  }
}

///|
fn find_variant(variants : Array[Variant], name : String) -> Variant? {
  for variant in variants {
    if variant.name == name {
      return Some(variant)
    }
  }
  None
}

///|
fn string_arrays_equal(left : Array[String], right : Array[String]) -> Bool {
  if left.length() != right.length() {
    return false
  }
  let mut i = 0
  while i < left.length() {
    if left[i] != right[i] {
      return false
    }
    i = i + 1
  }
  true
}

///|
fn compare_enum(
  old : ApiItem,
  new_ : ApiItem,
  changes : Array[CompatibilityChange],
) -> Unit {
  for old_variant in old.variants {
    match find_variant(new_.variants, old_variant.name) {
      None =>
        changes.push(
          make_change(
            Breaking,
            VariantRemoved,
            item_symbol(old) + "::" + old_variant.name,
            "enum variant removed",
            Some(old),
            Some(new_),
            "variant-removed",
          ),
        )
      Some(new_variant) =>
        if !string_arrays_equal(old_variant.payload, new_variant.payload) {
          changes.push(
            make_change(
              Breaking,
              VariantPayloadChanged,
              item_symbol(old) + "::" + old_variant.name,
              "enum variant payload changed",
              Some(old),
              Some(new_),
              "variant-payload-changed",
            ),
          )
        }
    }
  }
  for new_variant in new_.variants {
    if find_variant(old.variants, new_variant.name) is None {
      changes.push(
        make_change(
          Breaking,
          VariantAdded,
          item_symbol(new_) + "::" + new_variant.name,
          "enum variant added; downstream exhaustive matches may fail",
          Some(old),
          Some(new_),
          "variant-added",
        ),
      )
    }
  }
}

///|
fn find_method(methods : Array[ApiItem], name : String) -> ApiItem? {
  for trait_entry in methods {
    if trait_entry.name == name {
      return Some(trait_entry)
    }
  }
  None
}

///|
fn compare_trait(
  old : ApiItem,
  new_ : ApiItem,
  changes : Array[CompatibilityChange],
) -> Unit {
  for old_method in old.methods {
    match find_method(new_.methods, old_method.name) {
      None =>
        changes.push(
          make_change(
            Breaking,
            TraitMethodRemoved,
            item_symbol(old) + "::" + old_method.name,
            "trait method removed",
            Some(old),
            Some(new_),
            "trait-method-removed",
          ),
        )
      Some(new_method) => {
        let before = changes.length()
        compare_callable(old_method, new_method, changes)
        if changes.length() > before {
          changes.push(
            make_change(
              Breaking,
              TraitMethodChanged,
              item_symbol(old) + "::" + old_method.name,
              "trait method contract changed",
              Some(old),
              Some(new_),
              "trait-method-changed",
            ),
          )
        }
      }
    }
  }
  for new_method in new_.methods {
    if find_method(old.methods, new_method.name) is None {
      changes.push(
        make_change(
          Breaking,
          TraitMethodAdded,
          item_symbol(new_) + "::" + new_method.name,
          "required trait method added; existing implementations must change",
          Some(old),
          Some(new_),
          "trait-method-added",
        ),
      )
    }
  }
}

///|
fn compare_metadata(
  old : ApiItem,
  new_ : ApiItem,
  changes : Array[CompatibilityChange],
) -> Unit {
  let old_deprecated = has_attribute(old, "deprecated")
  let new_deprecated = has_attribute(new_, "deprecated")
  if !old_deprecated && new_deprecated {
    changes.push(
      make_change(
        Patch,
        DeprecationAdded,
        item_symbol(old),
        "deprecation marker added",
        Some(old),
        Some(new_),
        "deprecation-added",
      ),
    )
  } else if old_deprecated && !new_deprecated {
    changes.push(
      make_change(
        Patch,
        DeprecationRemoved,
        item_symbol(old),
        "deprecation marker removed",
        Some(old),
        Some(new_),
        "deprecation-removed",
      ),
    )
  }
  if old.docs != new_.docs {
    changes.push(
      make_change(
        Informational,
        DocumentationChanged,
        item_symbol(old),
        "public documentation changed",
        Some(old),
        Some(new_),
        "documentation-changed",
      ),
    )
  }
}

///|
fn compare_item(
  old : ApiItem,
  new_ : ApiItem,
  changes : Array[CompatibilityChange],
) -> Unit {
  if old.kind != new_.kind {
    changes.push(
      make_change(
        Breaking,
        ApiKindChanged,
        item_symbol(old),
        "declaration kind changed from \{old.kind.label()} to \{new_.kind.label()}",
        Some(old),
        Some(new_),
        "api-kind-changed",
      ),
    )
    return
  }
  compare_visibility(old, new_, changes)
  compare_type_parameters(old, new_, changes)
  match old.kind {
    Function | Method | TraitMethod => compare_callable(old, new_, changes)
    Struct => compare_struct(old, new_, changes)
    Enum => compare_enum(old, new_, changes)
    Trait => compare_trait(old, new_, changes)
    TypeAlias | Constant | LetBinding | ErrorType =>
      if old.return_type != new_.return_type {
        changes.push(
          make_change(
            Breaking,
            if old.kind == TypeAlias {
              AliasTargetChanged
            } else {
              ReturnTypeChanged
            },
            item_symbol(old),
            "public type changed from \{old.return_type} to \{new_.return_type}",
            Some(old),
            Some(new_),
            "public-type-changed",
          ),
        )
      }
    Type | Unknown => ()
  }
  compare_metadata(old, new_, changes)
}

///|
fn find_item(items : Array[ApiItem], target : ApiItem) -> ApiItem? {
  for item in items {
    if same_identity(item, target) {
      return Some(item)
    }
  }
  None
}

///|
fn compare_imports(
  old : PackageInterface,
  new_ : PackageInterface,
  changes : Array[CompatibilityChange],
) -> Unit {
  for import_ in old.imports {
    if !string_array_contains(new_.imports, import_) {
      changes.push(
        make_change(
          Informational,
          ImportRemoved,
          import_,
          "interface import removed",
          None,
          None,
          "import-removed",
        ),
      )
    }
  }
  for import_ in new_.imports {
    if !string_array_contains(old.imports, import_) {
      changes.push(
        make_change(
          Informational,
          ImportAdded,
          import_,
          "interface import added",
          None,
          None,
          "import-added",
        ),
      )
    }
  }
}

///|
/// Compare two parsed package interfaces and classify every public change.
pub fn compare_interfaces(
  old : PackageInterface,
  new_ : PackageInterface,
) -> CompatibilityReport {
  let changes : Array[CompatibilityChange] = []
  if old.package_name != new_.package_name {
    changes.push(
      make_change(
        Breaking,
        PackageRenamed,
        old.package_name,
        "package renamed from \{old.package_name} to \{new_.package_name}",
        None,
        None,
        "package-renamed",
      ),
    )
  }
  compare_imports(old, new_, changes)
  for old_item in old.items {
    match find_item(new_.items, old_item) {
      Some(new_item) => compare_item(old_item, new_item, changes)
      None =>
        changes.push(
          make_change(
            Breaking,
            ApiRemoved,
            item_symbol(old_item),
            "public API removed",
            Some(old_item),
            None,
            "api-removed",
          ),
        )
    }
  }
  for new_item in new_.items {
    if find_item(old.items, new_item) is None {
      changes.push(
        make_change(
          Feature,
          ApiAdded,
          item_symbol(new_item),
          "public API added",
          None,
          Some(new_item),
          "api-added",
        ),
      )
    }
  }
  {
    old_package: old.package_name,
    new_package: new_.package_name,
    old_source: old.source_name,
    new_source: new_.source_name,
    summary: summarize_changes(changes),
    changes,
    old_diagnostics: old.diagnostics,
    new_diagnostics: new_.diagnostics,
  }
}

///|
/// Convenience entry point for comparing two in-memory `.mbti` documents.
pub fn compare_text(
  old_source : String,
  new_source : String,
  old_name? : String = "old.mbti",
  new_name? : String = "new.mbti",
) -> CompatibilityReport {
  compare_interfaces(
    parse_interface(old_source, source_name=old_name),
    parse_interface(new_source, source_name=new_name),
  )
}
