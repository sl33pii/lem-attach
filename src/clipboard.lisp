;;;; clipboard.lisp
;;;;
;;;; Reading an image from the system clipboard.  Lem only knows the clipboard
;;;; as text, so the image is fetched with the tool of the session (wl-paste
;;;; on Wayland, xclip on X11) and saved to a file in `*image-directory*'.

(in-package :lem-attach)

(defparameter *clipboard-tools*
  '((:session "WAYLAND_DISPLAY"
     :list-types ("wl-paste" "--list-types")
     :read-type ("wl-paste" "--type"))
    (:session "DISPLAY"
     :list-types ("xclip" "-selection" "clipboard" "-out" "-target" "TARGETS")
     :read-type ("xclip" "-selection" "clipboard" "-out" "-target")))
  "How to read the clipboard, by session.  :SESSION is the environment
variable that tells the session is running, :LIST-TYPES the command that
prints the MIME types on offer (one per line) and :READ-TYPE the command that,
given a MIME type as its last argument, writes that content to its output.")

(defparameter *image-types*
  '(("image/png" . "png")
    ("image/jpeg" . "jpg")
    ("image/webp" . "webp")
    ("image/gif" . "gif"))
  "The MIME types taken from the clipboard, best first, and the file
extension of each.")

(defun clipboard-tool ()
  "The entry of `*clipboard-tools*' for the running session, or NIL."
  (find-if (lambda (tool)
             (uiop:getenvp (getf tool :session)))
           *clipboard-tools*))

(defun clipboard-types (tool)
  "The MIME types the clipboard offers.  NIL when it is empty or TOOL fails."
  (uiop:split-string
   (uiop:run-program (getf tool :list-types)
                     :output '(:string :stripped t)
                     :ignore-error-status t)
   :separator '(#\newline)))

(defun clipboard-image-type (tool)
  "The entry of `*image-types*' for the image in the clipboard, or NIL when
the clipboard holds no image."
  (let ((offered (ignore-errors (clipboard-types tool))))
    (find-if (lambda (image-type)
               (member (car image-type) offered :test #'string=))
             *image-types*)))

(defun new-image-pathname (extension)
  "A pathname in `*image-directory*' that does not exist yet."
  (multiple-value-bind (second minute hour day month year) (get-decoded-time)
    (loop :for count :from 0
          :for path := (merge-pathnames
                        (format nil "clipboard-~4,'0D~2,'0D~2,'0D-~2,'0D~2,'0D~2,'0D~[~:;-~:*~D~].~A"
                                year month day hour minute second count extension)
                        *image-directory*)
          :unless (probe-file path)
            :return path)))

(defun delete-old-images ()
  "Delete the images of `*image-directory*' older than `*image-max-age*'."
  (when *image-max-age*
    (let ((limit (- (get-universal-time) *image-max-age*)))
      (dolist (file (uiop:directory-files *image-directory* "clipboard-*.*"))
        (when (< (file-write-date file) limit)
          (ignore-errors (delete-file file)))))))

(defun empty-file-p (path)
  (with-open-file (stream path :element-type '(unsigned-byte 8))
    (zerop (file-length stream))))

(defun save-clipboard-image ()
  "Save the image of the system clipboard to a new file and return its
pathname.  Returns NIL when the clipboard holds no image."
  (alexandria:when-let* ((tool (clipboard-tool))
                         (image-type (clipboard-image-type tool)))
    (destructuring-bind (mime-type . extension) image-type
      (ensure-directories-exist *image-directory*)
      (delete-old-images)
      (let ((path (new-image-pathname extension)))
        (uiop:run-program (append (getf tool :read-type) (list mime-type))
                          :output path)
        (cond ((empty-file-p path)
               (delete-file path)
               nil)
              (t path))))))
