///|
/// Parsed Semantic Version 2.0 value.
pub(all) struct SemVersion {
  major : Int
  minor : Int
  patch : Int
  prerelease : String?
  build : String?
} derive(Debug, Eq)

///|
fn parse_decimal(text : String) -> Int? {
  let chars : Array[Char] = text.iter().collect()
  if chars.length() == 0 {
    return None
  }
  if chars.length() > 1 && chars[0] == '0' {
    return None
  }
  let mut value = 0
  for ch in chars {
    if ch < '0' || ch > '9' {
      return None
    }
    value = value * 10 + (ch.to_int() - '0'.to_int())
  }
  Some(value)
}

///|
fn valid_identifier(text : String, numeric_no_leading_zero : Bool) -> Bool {
  let chars : Array[Char] = text.iter().collect()
  if chars.length() == 0 {
    return false
  }
  let mut all_numeric = true
  for ch in chars {
    let valid = (ch >= 'a' && ch <= 'z') ||
      (ch >= 'A' && ch <= 'Z') ||
      (ch >= '0' && ch <= '9') ||
      ch == '-'
    if !valid {
      return false
    }
    if ch < '0' || ch > '9' {
      all_numeric = false
    }
  }
  !(numeric_no_leading_zero &&
  all_numeric &&
  chars.length() > 1 &&
  chars[0] == '0')
}

///|
fn valid_identifiers(text : String, numeric_no_leading_zero : Bool) -> Bool {
  for part in text.split(".") {
    if !valid_identifier(part.to_owned(), numeric_no_leading_zero) {
      return false
    }
  }
  true
}

///|
/// Parse a strict Semantic Version 2.0 string.
pub fn parse_semver(text : String) -> SemVersion? {
  let build_split = text.split("+").collect()
  if build_split.length() > 2 {
    return None
  }
  let core_and_pre = build_split[0].to_owned()
  let build = if build_split.length() == 2 {
    let value = build_split[1].to_owned()
    if !valid_identifiers(value, false) {
      return None
    }
    Some(value)
  } else {
    None
  }
  let pre_split = core_and_pre.split("-").collect()
  if pre_split.length() > 2 {
    return None
  }
  let core = pre_split[0].to_owned()
  let prerelease = if pre_split.length() == 2 {
    let value = pre_split[1].to_owned()
    if !valid_identifiers(value, true) {
      return None
    }
    Some(value)
  } else {
    None
  }
  let parts = core.split(".").collect()
  if parts.length() != 3 {
    return None
  }
  guard parse_decimal(parts[0].to_owned()) is Some(major) else { return None }
  guard parse_decimal(parts[1].to_owned()) is Some(minor) else { return None }
  guard parse_decimal(parts[2].to_owned()) is Some(patch) else { return None }
  Some({ major, minor, patch, prerelease, build })
}

///|
pub fn SemVersion::to_string(self : SemVersion) -> String {
  let builder = StringBuilder()
  builder.write_string("\{self.major}.\{self.minor}.\{self.patch}")
  match self.prerelease {
    Some(value) => builder.write_string("-" + value)
    None => ()
  }
  match self.build {
    Some(value) => builder.write_string("+" + value)
    None => ()
  }
  builder.to_string()
}

///|
/// Calculate a clean release version after applying a compatibility bump.
/// When `zero_major_breaking_minor` is enabled, breaking changes before 1.0
/// advance the minor version instead of jumping directly to 1.0.
pub fn next_version(
  current : SemVersion,
  bump : VersionBump,
  zero_major_breaking_minor? : Bool = true,
) -> SemVersion {
  let (major, minor, patch) = match bump {
    None => (current.major, current.minor, current.patch)
    Patch => (current.major, current.minor, current.patch + 1)
    Minor => (current.major, current.minor + 1, 0)
    Major =>
      if current.major == 0 && zero_major_breaking_minor {
        (0, current.minor + 1, 0)
      } else {
        (current.major + 1, 0, 0)
      }
  }
  { major, minor, patch, prerelease: None, build: None }
}

///|
pub fn recommend_version(
  current : String,
  report : CompatibilityReport,
  zero_major_breaking_minor? : Bool = true,
) -> String? {
  parse_semver(current).map(version => {
    next_version(
      version,
      report.summary.suggested_bump,
      zero_major_breaking_minor~,
    ).to_string()
  })
}
