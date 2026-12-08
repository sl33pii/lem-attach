;;;; commands.lisp
;;;;
;;;; The commands, and the key of the terminal.

(in-package :lem-attach)

(define-command attach-clipboard-image () ()
  "Attach the image of the system clipboard to the current buffer: it is
saved to a file and the path of the file is pasted."
  (let ((path (save-clipboard-image)))
    (unless path
      (editor-error "The clipboard holds no image"))
    (attach-files (list path))
    (message "Attached ~A" (file-namestring path))))

(define-command attach-image-or-send-key () ()
  "For a key of the terminal: attach the image of the system clipboard, or,
when the clipboard holds no image, send the key to the program as usual."
  (alexandria:if-let ((path (save-clipboard-image)))
    (attach-files (list path))
    (lem-terminal/terminal-mode::terminal-input)))

;; The terminal sends every key to its program, except the keys of the
;; commands in this list.
(dolist (command '(attach-clipboard-image attach-image-or-send-key))
  (pushnew command lem-terminal/terminal-mode::*bypass-commands*))

;; C-v is the key Claude Code reads an image from the clipboard with.
(define-key lem-terminal/terminal-mode::*terminal-mode-keymap*
  "C-v" 'attach-image-or-send-key)
