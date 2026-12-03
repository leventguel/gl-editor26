(defpackage :gl-editor.highlight.incremental-highlight
  (:use :cl)
  (:export
   :rehighlight-region))

(in-package #:gl-editor.highlight.incremental-highlight)

(defun rehighlight-region (buffer start end)
  (declare (ignore buffer start end))
  nil)
