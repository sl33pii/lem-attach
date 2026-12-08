;;;; drop.lisp
;;;;
;;;; Files dropped on the Lem window (SDL2 frontend).  Lem opens every dropped
;;;; file.  Here a file dropped on a terminal or a chat buffer (see
;;;; `*attach-on-drop-modes*') is attached to it instead; anywhere else Lem
;;;; still opens it.
;;;;
;;;; SDL2 reports each dropped file on its own and does not say where it fell.
;;;; So the files are collected for `*drop-delay*' ms, which also gives the
;;;; pointer time to come back to the window, and then they all go to the
;;;; window under the pointer.
;;;;
;;;; Lem has no hook for dropped files: `lem-sdl2::on-filedrop' is replaced,
;;;; and called for the files that are to be opened.  The SDL2 frontend is
;;;; looked up when Lem runs, so this file also loads in the ncurses frontend,
;;;; where it does nothing.

(in-package :lem-attach)

(defvar *drop-delay* 80
  "Milliseconds between the first file of a drop and its handling.")

(defvar *pending-drops* '()
  "The files dropped and not yet handled, last one first.")

(defvar *original-on-filedrop* nil
  "The `lem-sdl2::on-filedrop' of Lem, once ours has replaced it.")

;;; Where the drop fell

(defun pointer-over-lem-p ()
  (not (cffi:null-pointer-p
        (autowrap:ptr (uiop:symbol-call :sdl2-ffi.functions :sdl-get-mouse-focus)))))

(defun window-under-pointer ()
  "The window under the mouse pointer, or NIL when the pointer is not over Lem."
  (when (pointer-over-lem-p)
    (multiple-value-bind (pixel-x pixel-y) (uiop:symbol-call :sdl2 :mouse-state)
      (let ((display (uiop:symbol-call :lem-sdl2/display :current-display)))
        (values
         (focus-window-position
          (current-frame)
          (uiop:symbol-call :lem-sdl2/display :scaled-char-width display pixel-x)
          (uiop:symbol-call :lem-sdl2/display :scaled-char-height display pixel-y)
          :pixel-x pixel-x
          :pixel-y pixel-y))))))

(defun drop-window ()
  "The window a drop is for: the one under the pointer, or the current one
when that is not known or a prompt is waiting for an answer."
  (let ((window (ignore-errors (window-under-pointer))))
    (if (and window
             (member window (window-list))
             (not (active-prompt-window)))
        window
        (current-window))))

;;; What to do with it

(defun attach-on-drop-p (buffer)
  "True if a file dropped on BUFFER is attached to it instead of opened."
  (let ((mode (ensure-mode-object (buffer-major-mode buffer))))
    (some (lambda (attach-mode) (typep mode attach-mode))
          *attach-on-drop-modes*)))

(defun handle-pending-drops ()
  (let ((files (reverse (shiftf *pending-drops* '())))
        (window (drop-window)))
    (cond ((attach-on-drop-p (window-buffer window))
           (setf (current-window) window)
           (attach-files files))
          (t
           (mapc *original-on-filedrop* files)))
    (redraw-display)))

(defun queue-drop (file)
  (when (null *pending-drops*)
    (start-timer (make-timer 'handle-pending-drops :name "lem-attach drop")
                 *drop-delay*))
  (push file *pending-drops*))

;;; Taking the place of Lem's handler

(defun on-filedrop (file)
  "Called by the SDL2 event loop, in its thread, for each dropped file."
  (send-event (lambda () (queue-drop file))))

(defun sdl2-on-filedrop-symbol ()
  (alexandria:when-let ((package (find-package :lem-sdl2)))
    (find-symbol "ON-FILEDROP" package)))

(defun install-drop-handler ()
  (alexandria:when-let ((symbol (sdl2-on-filedrop-symbol)))
    (unless *original-on-filedrop*
      (setf *original-on-filedrop* (fdefinition symbol)))
    (setf (fdefinition symbol) #'on-filedrop)))

(defun uninstall-drop-handler ()
  (alexandria:when-let ((symbol (sdl2-on-filedrop-symbol)))
    (when *original-on-filedrop*
      (setf (fdefinition symbol) *original-on-filedrop*
            *original-on-filedrop* nil))))

(install-drop-handler)
