//! The one version string of this build, from the `VERSION` file at the root of the tree (read by `build.rs` into
//! `RF_VERSION`): a build can never carry a number that is not in the tree, and the release tag and the exe's file
//! name are made from the same file (see `.github/workflows/windows-build.yml`).

/// "1.2.0-rf.1": the upstream version it sits on, then the fork's own revision.
pub const VERSION: &str = env!("RF_VERSION");

/// "RustyFiles Fork 1.2.0-rf.1": what the window title and the About row say.
pub const TITLE: &str = concat!("RustyFiles Fork ", env!("RF_VERSION"));
