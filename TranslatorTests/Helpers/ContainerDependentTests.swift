import Testing

/// Parent suite for every test that touches the global `Container.shared`.
/// `.serialized` applies to nested suites too, so they never reset each other's registrations.
@Suite("Container-dependent", .serialized)
struct ContainerDependentTests {}
