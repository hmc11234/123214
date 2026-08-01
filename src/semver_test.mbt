///|
test "parse stable semantic version" {
  guard parse_semver("1.2.3") is Some(version) else { fail("not parsed") }
  inspect(version.major, content="1")
  inspect(version.minor, content="2")
  inspect(version.patch, content="3")
  inspect(version.to_string(), content="1.2.3")
}

///|
test "parse prerelease and build metadata" {
  guard parse_semver("2.0.0-rc.1+build.45") is Some(version) else {
    fail("not parsed")
  }
  inspect(version.prerelease == Some("rc.1"), content="true")
  inspect(version.build == Some("build.45"), content="true")
  inspect(version.to_string(), content="2.0.0-rc.1+build.45")
}

///|
test "reject missing semantic version component" {
  inspect(parse_semver("1.2") is None, content="true")
}

///|
test "reject leading zero in core number" {
  inspect(parse_semver("01.2.3") is None, content="true")
  inspect(parse_semver("1.02.3") is None, content="true")
}

///|
test "reject leading zero in numeric prerelease" {
  inspect(parse_semver("1.2.3-01") is None, content="true")
}

///|
test "allow zero inside alphanumeric prerelease" {
  inspect(parse_semver("1.2.3-rc01") is Some(_), content="true")
}

///|
test "reject invalid identifier character" {
  inspect(parse_semver("1.2.3-rc_1") is None, content="true")
}

///|
test "patch bump resets metadata" {
  guard parse_semver("1.2.3-rc.1+build") is Some(version) else {
    fail("not parsed")
  }
  inspect(next_version(version, Patch).to_string(), content="1.2.4")
}

///|
test "minor bump resets patch" {
  guard parse_semver("1.2.9") is Some(version) else { fail("not parsed") }
  inspect(next_version(version, Minor).to_string(), content="1.3.0")
}

///|
test "major bump resets minor and patch" {
  guard parse_semver("2.9.9") is Some(version) else { fail("not parsed") }
  inspect(next_version(version, Major).to_string(), content="3.0.0")
}

///|
test "pre-one breaking defaults to minor bump" {
  guard parse_semver("0.4.7") is Some(version) else { fail("not parsed") }
  inspect(next_version(version, Major).to_string(), content="0.5.0")
}

///|
test "pre-one breaking can force major bump" {
  guard parse_semver("0.4.7") is Some(version) else { fail("not parsed") }
  inspect(
    next_version(version, Major, zero_major_breaking_minor=false).to_string(),
    content="1.0.0",
  )
}

///|
test "recommend version from report" {
  let report = compare_text("pub fn old() -> Unit\n", "")
  inspect(recommend_version("1.4.2", report) == Some("2.0.0"), content="true")
}

///|
test "invalid current version has no recommendation" {
  let report = compare_text("", "pub fn added() -> Unit\n")
  inspect(recommend_version("latest", report) is None, content="true")
}
