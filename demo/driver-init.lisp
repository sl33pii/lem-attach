;;;; init.lisp of the Lem that capture.sh runs.  It loads your own config if
;;;; you have one (theme, font, keys), makes sure lem-attach is loaded, and
;;;; then runs scene.lisp in a thread: the scene sends keys with `send-event',
;;;; drops files with a real SDL drop event and saves frames with
;;;; weston-screenshooter.
(let ((own (merge-pathnames ".config/lem/init.lisp" (user-homedir-pathname))))
  (when (probe-file own)
    (load own)))
(in-package :lem-user)
(unless (find-package :lem-attach)
  (load (uiop:getenv "SHOT_LOAD")))

(defvar *shot-raw* (uiop:getenv "SHOT_RAW"))   ; where weston-screenshooter writes
(defvar *shot-out* (uiop:getenv "SHOT_OUT"))   ; where the named PNGs go
(defvar *shot-log* (uiop:getenv "SHOT_LOG"))

(defun shot-log (fmt &rest args)
  (with-open-file (o *shot-log* :direction :output :if-exists :append :if-does-not-exist :create)
    (apply #'format o fmt args)
    (terpri o)))

(defun k (spec)
  "Send the keys of SPEC (\"C-v\", \"Return\") as if typed."
  (dolist (key (lem-core::parse-keyspec spec))
    (lem-core::send-event key)
    (sleep 0.05)))

(defun type-text (text)
  (loop :for c :across text :do (k (if (char= c #\space) "Space" (string c)))))

(defun ev (thunk)
  "Run THUNK on the editor thread."
  (lem-core::send-event thunk))

(defun sdl3-function (name)
  "The function NAME of SDL3 itself.  Looked up with dlsym: the plain lookup
finds the function of the same name in the SDL2 layer."
  (cffi:foreign-funcall
   "dlsym"
   :pointer (cffi:foreign-funcall "dlopen" :string "libSDL3.so.0" :int 2 :pointer)
   :string name
   :pointer))

(defun drop (path)
  "Drop the file PATH on the Lem window, as the compositor would: an
SDL_EVENT_DROP_FILE pushed straight into SDL3, which Fedora's SDL2 (sdl2-compat)
runs on.  It reaches Lem through the same path as a real drop."
  (let ((push-event (sdl3-function "SDL_PushEvent")))
    (cffi:with-foreign-object (event :uint8 128)
      (dotimes (i 128) (setf (cffi:mem-aref event :uint8 i) 0))
      ;; SDL_DropEvent: type at 0, window at 16, the file name (`data') at 40.
      (setf (cffi:mem-ref event :uint32 0) #x1000
            (cffi:mem-ref event :uint32 16) (sdl2:get-window-id
                                             (lem-sdl2/display:display-window
                                              (lem-sdl2/display:current-display)))
            (cffi:mem-ref event :pointer 40) (cffi:foreign-string-alloc (namestring path)))
      (cffi:foreign-funcall-pointer push-event () :pointer event :bool))))

(defun shot (name)
  (sleep 0.3)
  (dolist (f (uiop:directory-files *shot-raw* "*.png")) (delete-file f))
  (uiop:run-program '("weston-screenshooter") :directory *shot-raw* :ignore-error-status t)
  (let ((f (first (uiop:directory-files *shot-raw* "*.png"))))
    (cond (f (uiop:copy-file f (merge-pathnames (format nil "~A.png" name) *shot-out*))
             (delete-file f)
             (shot-log "shot ~A" name))
          (t (shot-log "NO SHOT ~A" name)))))

(let ((script (uiop:getenv "SHOT_SCRIPT")))
  (when script
    (bt2:make-thread
     (lambda ()
       (sleep 4)
       (handler-case (load script) (error (e) (shot-log "ERROR ~A" e)))
       (shot-log "done ~A" script))
     :name "shot-driver")))
