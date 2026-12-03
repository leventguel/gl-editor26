(defpackage :gl-editor.render.render-math
  (:use :cl
        :gl-editor.core.nodes
        :gl-editor.fonts.glyph-atlas
        :gl-editor.core.math-engine.math-placement
        :gl-editor.core.math-engine.math-layout
        :gl-editor.render.math-box)
  (:export :render-math-node))

(in-package :gl-editor.render.render-math)

(defun render-math-node (node transform atlas color)
  ;; Math nodes contain an array of math-box objects.
  ;;
  ;; Each box already contains its final local geometry and its kind:
  ;;
  ;;   :glyph  -> draw through the glyph atlas
  ;;   :rect   -> draw as a solid rectangle
  ;;
  ;; draw-math-box owns that distinction.  This function is deliberately
  ;; only responsible for walking the boxes and passing the node transform
  ;; through unchanged.
  (loop for box across (node-children node)
        do (draw-math-box box transform atlas color)))
