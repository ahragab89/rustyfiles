# RustyFiles Fork

The version at the top of this file is the one `VERSION` holds, and the build, the release tag and the exe's file name are all
made from that file: `1.2.0-rf.2` is upstream 1.2.0 with the fork's second revision.

## 1.2.0-rf.2

- Its own icon everywhere: the rustyfiles mark with a small green dot on its corner (exe, taskbar, Alt+Tab, shortcuts, the About
  page), and the dot blinks - about a second lit, a second off - while the window is not the active one, and stays lit while it
  is. Legible at 16 px; the mark itself is untouched.
- The folders pinned to Quick Access in File Explorer now stand in the sidebar beside the program's own pins, in the same
  grid, with the same names and icons. One list, not two. A folder that is gone is skipped, and a pin removed here does not
  come back while Explorer still has it. Every item the app reads from the shell's Home folder is written to the log (name,
  parsing path, pin state, path, user and integrity level), and the read is tried again when the shell answers with nothing, so
  a machine where they do not show says why.
- It stands beside the copy it is a fork of: its own name (RustyFiles Fork), its own exe (rustyfiles-fork.exe), its own
  AppUserModelID, its own settings folder (%APPDATA%\rustyfiles-fork) and data folder, its own single-instance name, its own
  dialog DLL, its own archive program id and its own "Open with" name. It needs nothing of the other copy installed, and both
  can run at the same time.
- The version is in the title bar and in Settings, and it comes from one file in the tree, so a build cannot carry a stale one.
- A cascading folder menu: any folder's menu lists its subfolders, and a subfolder's own subfolders open beside it.
