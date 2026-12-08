(defsystem "lem-attach"
  :description "Attach images to terminals and chat buffers in Lem: paste them
from the clipboard or drop them on the window."
  :license "MIT"
  :depends-on ("lem" "lem-terminal" "alexandria")
  :pathname "src"
  :serial t
  :components ((:file "package")
               (:file "clipboard")
               (:file "attach")
               (:file "drop")
               (:file "commands")))
