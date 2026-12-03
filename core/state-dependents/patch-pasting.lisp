(defpackage :gl-editor.core.state-dependents.patch-pasting
  (:use :cl)
  (:import-from :gl-editor.core.editor.editor-state
                :editor-paste-ring
                :editor-paste-ring-index)
  (:export
   :paste-patch
   :paste-patch-mode
   :paste-patch-geometry
   :paste-patch-text-data
   :paste-patch-inverse-text-data))

(in-package :gl-editor.core.state-dependents.patch-pasting)

(defstruct paste-patch
  mode
  geometry
  text-data
  inverse-text-data)

(defun record-paste-patch (editor mode geom text inverse)
  (let ((patch (make-paste-patch
                :mode mode
                :geometry geom
                :text-data text
                :inverse-text-data inverse)))
    (push patch (editor-paste-ring editor))
    (setf (editor-paste-ring-index editor) 0)))
