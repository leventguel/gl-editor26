(defpackage :gl-editor.highlight.dirty-regions
  (:use :cl)
  (:export
   :dirty-region
   :make-dirty-region
   :dirty-region-start
   :dirty-region-end))

(in-package #:gl-editor.highlight.dirty-regions)

(defstruct dirty-region
  start
  end)
