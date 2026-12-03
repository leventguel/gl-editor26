;;;; position.lisp

(in-package #:gl-editor.core.document)

;; canonical editor document position
(defstruct document-position
  line
  logical-column
  anchor
  kind)
