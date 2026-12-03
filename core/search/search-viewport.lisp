(defpackage :gl-editor.core.search.search-viewport
  (:use :cl)
  (:export
   :scroll-match-into-view
   :center-match-in-viewport))

(in-package #:gl-editor.core.search.search-viewport)

(defun scroll-match-into-view (editor match)
  (declare (ignore editor match))
  nil)

(defun center-match-in-viewport (editor match)
  (declare (ignore editor match))
  nil)
