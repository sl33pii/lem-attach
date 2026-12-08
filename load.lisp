;;;; load.lisp
;;;;
;;;; Loads lem-attach from wherever this file is.  From init.lisp:
;;;;
;;;;   (load "~/path/to/lem-attach/load.lisp")
;;;;
;;;; The systems lem-attach depends on are already part of the running Lem.
;;;; While it loads they are marked immutable, so ASDF takes them as they are:
;;;; a Lem binary cannot read lem.asd again (it would stop at "Don't know how
;;;; to REQUIRE").

(let ((asdf/system-registry:*immutable-systems* (make-hash-table :test 'equal))
      (directory (uiop:pathname-directory-pathname
                  (or *load-truename* *default-pathname-defaults*))))
  (dolist (system '("lem" "lem-terminal" "alexandria"))
    (when (asdf:registered-system system)
      (asdf:register-immutable-system system)))
  (asdf:load-asd (merge-pathnames "lem-attach.asd" directory))
  (asdf:load-system "lem-attach"))
