# lem-attach

Lem extension (Common Lisp) that pastes clipboard images into Lem's terminal as
a file path (`C-v`) and turns files dropped on a terminal window into pasted
paths instead of opening them.

## Layout

| file | job |
|---|---|
| `load.lisp` | what users `load` from `init.lisp`; registers the ASDF system and loads it |
| `lem-attach.asd` | the system; `src/` is loaded in order (`:serial t`) |
| `src/package.lisp` | package and exported settings (`*image-directory*`, `*image-max-age*`, `*attach-on-drop-modes*`, `attachment-text`) |
| `src/clipboard.lisp` | asks `wl-paste` / `xclip` what the clipboard holds, saves the image |
| `src/attach.lisp` | pastes paths into a buffer through Lem's `paste-using-mode` |
| `src/drop.lisp` | takes over the SDL2 frontend's drop handler |
| `src/commands.lisp` | `attach-clipboard-image`, the `C-v` binding |
| `demo/` | retakes the README screenshots in a headless weston |

## Running and checking

No test suite. Try changes in a real Lem built from source:

```lisp
(load "~/path/to/lem-attach/load.lisp")   ; again after each change
```

`*.fasl` is ignored. `demo/capture.sh` regenerates `img/` (needs `weston`,
`lem`, `claude`; set `DEMO_DIR`, see the comment at its top). It never submits
the prompt.

## Things to keep in mind

- `load.lisp` marks `lem`, `lem-terminal` and `alexandria` as immutable
  systems: a Lem binary cannot load `lem.asd` again. Don't add dependencies
  that are not already part of the running Lem.
- Two things replace Lem internals because Lem has no hook for them, and are
  the first to break on a Lem update: `drop.lisp` replaces
  `lem-sdl2::on-filedrop`, and `commands.lisp` adds to the terminal's
  `*bypass-commands*`. Keep the README's list of them current.
- With no image in the clipboard, `C-v` must still reach the program in the
  terminal.
- A drop on a terminal, or on a buffer whose mode is in
  `*attach-on-drop-modes*`, pastes the path; a drop anywhere else still opens
  the file, as Lem always did.
- SDL2 does not say where a drop landed: files are held 80 ms and go to the
  window under the pointer, falling back to the current window.
- Paths are quoted only when they need it. Nothing here is specific to Claude
  Code; keep it generic.
- Pasted images go to `~/.cache/lem-attach/` and expire after a week by default.

## Style

Files start with a `;;;;` header saying what they do. README.md is the user
guide, first person, short.
