;;;; attach.lisp
;;;;
;;;; Attaching files to a buffer: their paths are pasted the way the buffer
;;;; takes pasted text (`paste-using-mode').  A terminal sends them to its
;;;; program as a bracketed paste; any other buffer inserts them at the cursor.

(in-package :lem-attach)

(defgeneric attachment-text (mode pathnames)
  (:documentation "The text to paste into a buffer of major mode MODE (a mode
object) to attach the files PATHNAMES.  Add a method to change how a mode
writes them, a Markdown image link for instance."))

(defmethod attachment-text (mode pathnames)
  (format nil "~{~A~^ ~}" (mapcar #'uiop:native-namestring pathnames)))

(defmethod attachment-text ((mode lem-terminal/terminal-mode::terminal-mode) pathnames)
  "As a terminal emulator writes dropped files: each path quoted for the shell
when it needs it, and followed by a space."
  (format nil "~{~A ~}"
          (mapcar (lambda (pathname)
                    (uiop:escape-sh-token (uiop:native-namestring pathname)))
                  pathnames)))

(defun current-mode-object ()
  (ensure-mode-object (buffer-major-mode (current-buffer))))

(defun attach-files (pathnames)
  "Attach the files PATHNAMES to the current buffer."
  (let ((mode (current-mode-object)))
    (paste-using-mode mode (attachment-text mode pathnames))))
