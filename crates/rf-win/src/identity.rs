//! This build's own name and its own places: two file managers that share a name share their settings, their
//! single-instance name, their taskbar group and their shell registrations, and this build has to stand beside the
//! one it is a fork of without touching it.
//!
//! Everything that Windows keys on comes from here: the folders under `%APPDATA%` / `%LOCALAPPDATA%`, the named
//! objects of the single instance and of the shell host, the AppUserModelID the taskbar groups by, the dialog DLL,
//! and the names of the shell registrations ("Open with", Default apps).

/// What the window title, the menus and the registrations call it. Clearly the fork, clearly not upstream.
pub const NAME: &str = "RustyFiles Fork";

/// The identity in one word: folder names, named objects, registry keys. Lower case, no spaces.
pub const ID: &str = "rustyfiles-fork";

/// The program's file name (and what the dialog DLL looks for beside itself).
pub const EXE: &str = "rustyfiles-fork.exe";

/// The AppUserModelID of this build's windows: its own, so the taskbar keeps its buttons and its jump list apart from
/// the other copy's. (An installed copy's shortcuts carry `velopack.<pack id>`, see `rf-app`'s installer.)
pub const AUMID: &str = "RustyFiles.Fork";

/// The Open / Save dialog DLL of this build: its own name, so one copy's uninstall cannot take the other's away.
pub const DIALOG_DLL: &str = "rustyfiles_fork_dialog.dll";

/// The program id archives are offered under ("Open with", Default apps): ours, never upstream's.
pub const ARCHIVE_PROGID: &str = "RustyFilesFork.Archive";

/// The name under `RegisteredApplications`.
pub const REG_APP_NAME: &str = "RustyFilesFork";

/// The shell host program of the "hide Explorer's taskbar" switch (see `rf-shellguard`).
pub const SHELL_HOST_EXE: &str = "rustyfiles-fork-shellguard.exe";
