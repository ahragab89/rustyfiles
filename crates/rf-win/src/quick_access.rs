//! The folders pinned to Quick Access in File Explorer, read so that they can stand in the sidebar beside the pins
//! made here (Arke reads the same place, and he wants the pins he makes in Explorer to show the same way).
//!
//! Read only: nothing here changes Explorer's pins. The Quick Access shell folder lists the folders pinned there
//! together with the ones Explorer has only used lately, so each item's `System.Home.IsPinned` tells the two apart.
//!
//! Blocks (COM, the shell): call it from a worker thread.

use std::path::PathBuf;

use windows::Win32::Foundation::PROPERTYKEY;
use windows::Win32::System::Com::CoTaskMemFree;
use windows::Win32::System::SystemServices::{SFGAO_FOLDER, SFGAO_STREAM};
use windows::Win32::UI::Shell::PropertiesSystem::PSGetPropertyKeyFromName;
use windows::Win32::UI::Shell::{
    BHID_EnumItems, IEnumShellItems, IShellItem, IShellItem2, SHCreateItemFromParsingName, SIGDN_FILESYSPATH,
};
use windows::core::{Interface, w};

use crate::shell::ensure_com;

/// Windows 10's Quick Access: the folders pinned to the top of Explorer's navigation pane, and the recent ones.
pub const QUICK_ACCESS: &str = "shell:::{679f85cb-0220-4080-b29b-5540cc05aab6}";

/// The folders pinned to Quick Access, in Explorer's order.
///
/// `None` when Quick Access cannot be read at all (an old Windows without it, or no COM on this thread), which is not
/// the same as nothing being pinned. A folder that is not on disk any more is left out, so a pin on a deleted folder
/// never becomes a row that opens nothing.
pub fn read_pins() -> Option<Vec<PathBuf>> {
    ensure_com();
    let mut key = PROPERTYKEY::default();
    // SAFETY: the name is a NUL-terminated literal and `key` a valid out pointer; COM is up on this thread.
    if unsafe { PSGetPropertyKeyFromName(w!("System.Home.IsPinned"), &raw mut key) }.is_err() {
        // (a Windows without the property: nothing could be told apart from the folders merely used lately)
        return None;
    }
    // SAFETY: as above; the parsing name is a NUL-terminated literal.
    let home: IShellItem = unsafe { SHCreateItemFromParsingName(w!("shell:::{679f85cb-0220-4080-b29b-5540cc05aab6}"), None) }.ok()?;
    // SAFETY: as above.
    let items: IEnumShellItems = unsafe { home.BindToHandler(None, &BHID_EnumItems) }.ok()?;
    let mut pins: Vec<PathBuf> = Vec::new();
    let mut looked_at = 0usize;
    let mut answered = 0usize;
    loop {
        let mut batch: [Option<IShellItem>; 32] = Default::default();
        let mut got = 0u32;
        // SAFETY: as above; `batch` has room for the 32 items asked for.
        if unsafe { items.Next(&mut batch, Some(&mut got)) }.is_err() || got == 0 {
            break;
        }
        for item in batch.into_iter().take(got as usize).flatten() {
            looked_at += 1;
            // SAFETY: as above.
            let Ok(flags) = (unsafe { item.GetAttributes(SFGAO_FOLDER | SFGAO_STREAM) }) else { continue };
            // only file-system folders: a Zip file is a shell folder too, but it is a stream
            if !flags.contains(SFGAO_FOLDER) || flags.contains(SFGAO_STREAM) {
                continue;
            }
            let Ok(details) = item.cast::<IShellItem2>() else { continue };
            // SAFETY: as above; the key outlives the call.
            let Ok(pinned) = (unsafe { details.GetBool(&key) }) else { continue };
            answered += 1;
            if !pinned.as_bool() {
                continue;
            }
            // SAFETY: as above.
            let Ok(name) = (unsafe { item.GetDisplayName(SIGDN_FILESYSPATH) }) else { continue };
            // SAFETY: a NUL-terminated string the shell allocated for this caller; copied before it is freed.
            let path = unsafe { name.to_string() }.ok();
            unsafe { CoTaskMemFree(Some(name.0 as *const _)) };
            let Some(path) = path.filter(|p| !p.is_empty()).map(PathBuf::from) else { continue };
            if path.is_dir() {
                pins.push(path);
            }
        }
    }
    // Items were there but not one could say whether it is pinned: the property is not available here, which is not
    // "nothing is pinned".
    if looked_at > 0 && answered == 0 {
        return None;
    }
    Some(pins)
}
