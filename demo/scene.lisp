(in-package :lem-user)
;; The scene of the screenshots: Claude Code in a Lem terminal, an image pasted
;; from the clipboard with C-v and a file dropped on the window; then the same
;; file dropped on a shell.  Nothing is sent to Claude: the prompt is never
;; submitted.
(defvar *dropped-image* (uiop:getenv "DEMO_DROPPED_IMAGE"))

(defun new-terminal ()
  (ev (lambda ()
        (lem-terminal/terminal-mode::terminal t)
        (delete-other-windows)))
  (sleep 3))

(new-terminal)
(type-text "claude") (k "Return")
(sleep 12)
(shot "claude")

(k "C-v") (sleep 2)
(shot "paste")

(drop *dropped-image*) (sleep 2)
(shot "drop")

(type-text "why does the second chart dip in march?") (sleep 1)
(shot "ask")

(new-terminal)
(type-text "file ")
(drop *dropped-image*) (sleep 2)
(k "Return") (sleep 1)
(shot "shell")
