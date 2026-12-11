//! The folders pinned to Quick Access in File Explorer join the sidebar's pins, in the same grid as the ones pinned
//! here (Arke takes them in the same way, and he wants the pins he makes in Explorer to show like that).
//!
//! One way only: RustyFiles reads Explorer's pins and never changes them. A folder pinned in Explorer is added once;
//! unpinning it in Explorer leaves the pin here alone (it is the user's pin now), and a pin removed here stays
//! removed while the folder is still pinned in Explorer - that is what `Settings::quick_access_seen` remembers.

use std::collections::HashSet;
use std::path::{Path, PathBuf};

use crate::settings::Settings;

/// A path as Windows compares them: no case, one kind of separator, no trailing one.
fn key(p: &Path) -> String {
    p.to_string_lossy().replace('/', "\\").trim_end_matches('\\').to_lowercase()
}

/// The folders to add, and whether what Explorer has pinned changed since the last read.
///
/// `current` is the pins as the sidebar shows them now, used when no pins were ever chosen (the settings then hold the
/// default folders, `None`, and the list has to be written out before a pin can be added to it).
fn compute(settings: &Settings, explorer: &[PathBuf], current: &[PathBuf]) -> (Vec<PathBuf>, bool) {
    let seen: HashSet<String> = settings.quick_access_seen.iter().flatten().map(|p| key(p)).collect();
    let pins: Vec<PathBuf> = settings.pinned.clone().unwrap_or_else(|| current.to_vec());
    let mut have: HashSet<String> = pins.iter().map(|p| key(p)).collect();
    let mut added = Vec::new();
    for path in explorer {
        let k = key(path);
        // (pinned in Explorer before and removed here since: the user's choice stands)
        if seen.contains(&k) || have.contains(&k) || !path.is_dir() {
            continue;
        }
        have.insert(k);
        added.push(path.clone());
    }
    let seen_changed = settings.quick_access_seen.as_deref() != Some(explorer);
    (added, seen_changed)
}

/// Whether reading Explorer's pins would change anything (nothing is written when it would not).
pub fn would_change(settings: &Settings, explorer: &[PathBuf], current: &[PathBuf]) -> bool {
    let (added, seen_changed) = compute(settings, explorer, current);
    !added.is_empty() || seen_changed
}

/// Adds the folders Explorer has pinned and that are not pins here, and remembers what Explorer has pinned.
/// Returns the folders it added.
pub fn sync(settings: &mut Settings, explorer: &[PathBuf], current: &[PathBuf]) -> Vec<PathBuf> {
    let (added, seen_changed) = compute(settings, explorer, current);
    if !added.is_empty() {
        let mut pins = settings.pinned.clone().unwrap_or_else(|| current.to_vec());
        pins.extend(added.iter().cloned());
        settings.pinned = Some(pins);
    }
    if seen_changed {
        settings.quick_access_seen = Some(explorer.to_vec());
    }
    added
}

#[cfg(test)]
mod tests {
    use super::*;

    /// A real folder (a pin whose folder is gone is skipped, so the tests need folders that are there).
    fn dir(name: &str) -> PathBuf {
        let p = std::env::temp_dir().join("rf-quick-access-tests").join(name);
        std::fs::create_dir_all(&p).expect("a test folder");
        p
    }

    #[test]
    fn a_pin_made_in_explorer_joins_the_pins() {
        let (a, b) = (dir("a"), dir("b"));
        let mut s = Settings::default();
        let added = sync(&mut s, &[a.clone(), b.clone()], &[]);
        assert_eq!(added, vec![a.clone(), b.clone()]);
        assert_eq!(s.pinned, Some(vec![a.clone(), b.clone()]));
        assert_eq!(s.quick_access_seen, Some(vec![a, b]));
    }

    #[test]
    fn the_defaults_stay_in_front_and_are_not_doubled() {
        let (desk, extra) = (dir("desk"), dir("extra"));
        let mut s = Settings::default();
        // no pins chosen yet: the defaults are the list, and one of them is pinned in Explorer too
        let added = sync(&mut s, &[desk.clone(), extra.clone()], &[desk.clone()]);
        assert_eq!(added, vec![extra.clone()]);
        assert_eq!(s.pinned, Some(vec![desk, extra]));
    }

    #[test]
    fn a_folder_pinned_here_already_is_not_doubled() {
        let a = dir("mine");
        let mut s = Settings { pinned: Some(vec![a.clone()]), ..Settings::default() };
        // (the same folder, written with the other case and a trailing separator)
        let other = PathBuf::from(a.to_string_lossy().to_uppercase() + "\\");
        assert!(sync(&mut s, &[other], &[a.clone()]).is_empty());
        assert_eq!(s.pinned, Some(vec![a]));
    }

    #[test]
    fn a_pin_removed_here_does_not_come_back() {
        let a = dir("removed");
        let mut s = Settings::default();
        sync(&mut s, &[a.clone()], &[]);
        // removed in the sidebar, the folder still pinned in Explorer
        s.pinned = Some(Vec::new());
        assert!(sync(&mut s, &[a.clone()], &[]).is_empty());
        assert_eq!(s.pinned, Some(Vec::new()));
    }

    #[test]
    fn a_pin_made_later_comes_in() {
        let (a, b) = (dir("first"), dir("later"));
        let mut s = Settings::default();
        sync(&mut s, &[a.clone()], &[]);
        assert_eq!(sync(&mut s, &[a, b.clone()], &[]), vec![b.clone()]);
        assert_eq!(s.pinned, Some(vec![dir("first"), b]));
    }

    #[test]
    fn a_pin_on_a_folder_that_is_gone_is_skipped() {
        let gone = std::env::temp_dir().join("rf-quick-access-tests").join("never made");
        let mut s = Settings::default();
        assert!(sync(&mut s, &[gone.clone()], &[]).is_empty());
        assert_eq!(s.pinned, None, "nothing to add, so the defaults stay the defaults");
        assert_eq!(s.quick_access_seen, Some(vec![gone]));
    }

    #[test]
    fn nothing_changes_when_nothing_is_new() {
        let a = dir("same");
        let mut s = Settings::default();
        sync(&mut s, &[a.clone()], &[]);
        assert!(!would_change(&s, &[a], &[]));
        assert!(sync(&mut s, &[], &[]).is_empty());
    }
}
