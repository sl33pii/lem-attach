;;;; package.lisp
;;;;
;;;; lem-attach hands files to the buffers where you talk to a program: a
;;;; terminal (Claude Code, a shell) or the input buffer of a chat.  A file is
;;;; "attached" by pasting its path, which is what terminal emulators do when
;;;; you drop a file on them, and what Claude Code turns into `[Image #1]'.
;;;;
;;;;   clipboard.lisp   read an image from the system clipboard into a file
;;;;   attach.lisp      paste file paths into a window
;;;;   drop.lisp        files dropped on the Lem window (SDL2 frontend)
;;;;   commands.lisp    the commands and their keys
;;;;
;;;; This file: the package and the settings.

(uiop:define-package :lem-attach
  (:use :cl :lem)
  (:export
   ;; settings
   #:*image-directory*
   #:*image-max-age*
   #:*attach-on-drop-modes*
   ;; commands
   #:attach-clipboard-image
   #:attach-image-or-send-key
   ;; for other extensions
   #:attachment-text
   #:attach-files
   #:save-clipboard-image))
(in-package :lem-attach)

(defvar *image-directory*
  (merge-pathnames "lem-attach/" (uiop:xdg-cache-home))
  "Where the images pasted from the clipboard are saved.")

(defvar *image-max-age* (* 7 24 60 60)
  "Seconds a pasted image is kept in `*image-directory*'.  Older ones are
deleted the next time an image is pasted.  NIL keeps them forever.")

(defun mode-symbol (name package)
  "The symbol NAME of PACKAGE, or NIL when that extension is not loaded."
  (alexandria:when-let ((package (find-package package)))
    (find-symbol name package)))

(defvar *attach-on-drop-modes*
  (remove nil (list (mode-symbol "TERMINAL-MODE" :lem-terminal/terminal-mode)
                    (mode-symbol "CLAUDE-CODE-QUERY-MODE" :lem-claude-code)))
  "Major modes whose buffers take a dropped file as an attachment: its path
is pasted.  In any other buffer Lem opens the dropped file, as it always did.")
