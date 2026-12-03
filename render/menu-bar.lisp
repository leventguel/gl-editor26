(defpackage :gl-editor.render.menu-bar
  (:use :cl
        :gl-editor.core.colors
        :gl-editor.core.config
        :gl-editor.core.transform
        :gl-editor.core.nodes
        :gl-editor.core.gl-init
        :gl-editor.core.editor.editor-state
        :gl-editor.core.state-dependents.visual-lines
        :gl-editor.render.render-node
        :gl-editor.render.render-text
        )
  (:import-from :gl-editor.fonts.glyph-atlas
                :glyph-atlas
                :glyph-atlas-char-width
                :glyph-atlas-line-height
		:glyph-atlas-ascent)
  (:export :draw-menu-bar))

(in-package :gl-editor.render.menu-bar)

(defun draw-menu-bar (editor atlas)
  (let* ((char-w (round (glyph-atlas-char-width atlas)))
         (menu-h (round (glyph-atlas-line-height atlas)))
         (item-x *ui-menu-left-margin*)
         (item-y (+ *ui-padding-y* (glyph-atlas-ascent atlas)))
         (vp     (editor-viewport editor))
         (x      (editor-viewport-x vp))
         (y      (editor-viewport-y vp))
         (w      (+ x (editor-viewport-width vp) *scrollbar-width*))
         (h      (editor-viewport-height vp))
         (tform (make-identity-transform)))

    ;; Background bar
    (destructuring-bind (r g b a)
        (theme-color *default-theme* :ui-menu-background)
      (draw-colored-quad 0 0 w menu-h r g b a))

    #|
    (draw-colored-quad
    0
    0
    w
    menu-h
    0.2 0.2 0.2 1.0)
    |#

    ;; Menu items
    (dolist (item '("FILE" "EDIT" "VIEW" "HELP"))
      (let* ((item-width (text-width atlas item))
             (node (make-node
                    :x item-x
                    :y item-y
                    :width 0
                    :height 0
                    :children (vector item))))
        (render-ui-text-node node tform atlas (theme-color *default-theme* :ui-menu-text))

        ;; Advance X by item width + gap
        (incf item-x (+ item-width *ui-menu-item-gap*))))))
