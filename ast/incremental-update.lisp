(defpackage :gl-editor.ast.incremental-update
  (:use :cl)
  (:export
   :update-ast-region
   :invalidate-ast-region))

(in-package #:gl-editor.ast.incremental-update)

(defun update-ast-region (editor start end)
  (declare (ignore editor start end))
  nil)

(defun invalidate-ast-region (editor start-end)
  (declare (ignore editor start end))
  nil)
