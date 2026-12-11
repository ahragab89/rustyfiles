# RustyFiles Fork

The version at the top of this file is the one `VERSION` holds, and the build, the release tag and the exe's file name are all
made from that file: `1.2.0-rf.1` is upstream 1.2.0 with the fork's first revision.

## 1.2.0-rf.1

- The folders pinned to Quick Access in File Explorer now stand in the sidebar beside the program's own pins, in the same
  grid, with the same names and icons. One list, not two. A folder that is gone is skipped, and a pin removed here does not
  come back while Explorer still has it. Every item the app reads from the shell's Home folder is written to the log (name,
  parsing path, pin state, user and integrity level), so a machine where they do not show says why.
- It stands beside the copy it is a fork of: its own name (RustyFiles Fork), its own exe (rustyfiles-fork.exe), its own
  AppUserModelID, its own settings folder (%APPDATA%\rustyfiles-fork) and data folder, its own single-instance name, its own
  dialog DLL, its own archive program id and its own "Open with" name. Both can be installed and run at the same time.
- The version is in the title bar and in Settings, and it comes from one file in the tree, so a build cannot carry a stale one.
- A cascading folder menu: any folder's menu lists its subfolders, and a subfolder's own subfolders open beside it.
