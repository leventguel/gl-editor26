(defpackage :gl-editor.highlight.theme
  (:use :cl)
  (:export
   :*theme-colors*
   :theme-color))

(in-package #:gl-editor.highlight.theme)

(defparameter *theme-colors*
  (make-hash-table))

(defun theme-color (category)
  (gethash category *theme-colors*))
