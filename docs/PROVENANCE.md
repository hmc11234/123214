# Source and provenance

MoonCompat is an original implementation developed in this repository. It is
not a port of another compatibility checker and contains no copied third-party
source code. The reusable `src` package has no third-party runtime dependency;
the CLI uses a small Node.js filesystem boundary declared in MoonBit.

The implementation uses two public specifications as behavioral references:

- the `.mbti` interface text emitted by the MoonBit toolchain;
- Semantic Versioning 2.0.0 for release recommendations.

The files under `examples/` and all interface strings in tests are synthetic
fixtures written for this project. They do not contain private, commercial, or
redistributed project code.

AI-assisted development tools may be used for implementation review, test
coverage, documentation and debugging, as allowed by the event rules. The
maintainer reviews the resulting behavior, owns the technical decisions, and
verifies the project with formatting, strict compilation, automated tests and
end-to-end examples.

Other public MoonBit API compatibility tools are named in the README only to
make the ecosystem boundary explicit. They are comparison points, not code or
design dependencies of MoonCompat.
