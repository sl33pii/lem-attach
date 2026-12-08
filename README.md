# lem-attach: paste and drop images into Lem's terminal

I run [Claude Code](https://claude.com/claude-code) inside a
[Lem](https://github.com/lem-project/lem) terminal, and the one thing I missed from a normal
terminal emulator was showing it a screenshot: `Ctrl+V` did nothing, and a file dragged onto
the window got opened by Lem instead of landing in the chat. This fixes both.

![An image pasted with C-v, then a file dropped on the window](img/demo.gif)

## What it does

**Paste.** `C-v` in a terminal looks at the system clipboard. If there's an image in it (a
screenshot you just took, "Copy image" in a browser), the image is saved to a file and the
path is pasted. Claude Code turns that into `[Image #1]`. If there's no image, `C-v` goes to
the program like before.

![C-v with a screenshot in the clipboard](img/paste.png)

**Drop.** Drag a file from the file manager (or anything that hands out files) onto a terminal
window and its path is pasted, which is what every terminal emulator does. It goes to the
window under the pointer, and that window gets the focus. Several files at once are fine.

![A file dropped on the Claude Code prompt](img/drop.png)

It isn't tied to Claude Code. A terminal gets the path, quoted if it needs it, and the program
does what it wants with it:

![A file with a space in its name, dropped on a shell](img/shell.png)

Dropping a file on any other buffer still opens it, as Lem always did. The exception is the
input buffer of Lem's own `claude-code` chat, which takes the path as text.

`M-x attach-clipboard-image` does the paste in any buffer: in a normal one the path is
inserted at the cursor.

## Install

```sh
git clone https://github.com/sl33pii/lem-attach ~/.local/share/lem/extensions/lem-attach
```

and in `~/.config/lem/init.lisp`:

```lisp
(load "~/.local/share/lem/extensions/lem-attach/load.lisp")
```

You need a recent Lem built from source with the terminal extension working, and `wl-paste`
(wl-clipboard) on Wayland or `xclip` on X11 for the paste. Dropping needs the SDL2 frontend;
under ncurses your terminal emulator already pastes dropped files by itself.

## Settings

```lisp
;; Where pasted images are saved, and for how long (seconds; NIL = forever).
(setf lem-attach:*image-directory* #p"~/Pictures/pasted/")
(setf lem-attach:*image-max-age* (* 24 60 60))

;; More modes where a dropped file is attached instead of opened.
(push 'lem-markdown-mode:markdown-mode lem-attach:*attach-on-drop-modes*)

;; How a mode writes an attached file.  Here, Markdown gets an image link.
(defmethod lem-attach:attachment-text ((mode lem-markdown-mode:markdown-mode) pathnames)
  (format nil "~{![](~A)~^ ~}" (mapcar #'uiop:native-namestring pathnames)))

;; Another key for the paste, or none in the terminal.
(define-key *global-keymap* "C-c v" 'lem-attach:attach-clipboard-image)
(undefine-key lem-terminal/terminal-mode::*terminal-mode-keymap* "C-v")
```

Pasted images go to `~/.cache/lem-attach/` and are deleted after a week.

## How it works

| File | |
|---|---|
| `src/clipboard.lisp` | asks `wl-paste` / `xclip` what the clipboard holds and saves the image |
| `src/attach.lisp` | pastes paths into a buffer through Lem's `paste-using-mode` |
| `src/drop.lisp` | takes over the SDL2 frontend's drop handler |
| `src/commands.lisp` | the two commands and the `C-v` binding |

Things that can break on a Lem update, since Lem has no hook for them: `drop.lisp` replaces
`lem-sdl2::on-filedrop`, and `commands.lisp` adds its commands to the terminal's
`*bypass-commands*` (the list of commands that are not sent to the program as keys).

SDL2 doesn't say where a drop landed. The files are held for 80 ms, by then the pointer is
back over the window, and they go to the Lem window under it. If the pointer can't be read,
they go to the current window.

## The screenshots

`demo/capture.sh` retakes them: the real `lem` and the real `claude` inside a headless
`weston`, nothing sent to Claude. A headless compositor has no clipboard and no mouse, so
there the clipboard is a stand-in `wl-paste` and the drop is an SDL event pushed by hand; Lem
receives both the way it does on a real desktop. A drag with a real pointer is not scripted.

## Licence

MIT.
