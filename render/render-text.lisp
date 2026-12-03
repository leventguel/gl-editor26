(defpackage :gl-editor.render.render-text
  (:use :cl
        :gl-editor.core.colors
        :gl-editor.core.config
        :gl-editor.core.editor.editor-state
        :gl-editor.core.state-dependents.visual-lines)
  (:import-from :gl
                :use-program
                :bind-texture
                :active-texture
                :uniformi
                :uniformf
                :draw-arrays
                :bind-vertex-array
                :bind-buffer
                :buffer-data)
  (:import-from :gl-editor.core.transform
                :translate
                :apply-transform)
  (:import-from :gl-editor.core.nodes
                :node-x
                :node-y
                :node-width
                :node-height
                :node-children)
  (:import-from :gl-editor.core.gl-init
                :*shader-program*
                :*vao*
                :*vbo*)
  (:import-from :gl-editor.fonts.glyph-atlas
                :glyph
		:glyph-atlas-char-width
                :glyph-atlas-line-height
                :glyph-atlas-get-glyph
                :glyph-atlas-texture-id
                :glyph-u0 :glyph-v0 :glyph-u1 :glyph-v1
                :glyph-w  :glyph-h
                :glyph-xoff :glyph-yoff
                :glyph-xadv
                :glyph-atlas-ascent
                :glyph-atlas-scale)
  (:import-from :gl-editor.core.state-dependents.visual-lines
		:visual-layout-default-char-width
		:visual-layout-default-line-height)
  (:export :text-width
           :text-height
           :text-column->pixel-x
           :render-text-node
           :render-ui-text-node
           :render-ui-modal-text-node))


(in-package :gl-editor.render.render-text)


(defun sf (x) (coerce x 'single-float))

;; IMPORTANT:
;; This editor uses fixed visual columns.
;; Do NOT use glyph-xadv or glyph-w for cursor, selection,
;; layout, hit-testing, or logical/visual mapping as much as possible.
;; Glyph metrics belong only in the final rendering stage.

(defun text-width (atlas string)
  (* (round (glyph-atlas-char-width atlas))
     (length string)))


(defun text-height (atlas string)
  (* (round (glyph-atlas-line-height atlas))
     (length string)))

#+(or)
(defun text-height (atlas string)
  (let* ((editor *current-editor*)
	 (layout (editor-visual-lines editor)))
    (* (visual-layout-default-line-height layout)
       (length string))))

(defun text-column->pixel-x (atlas text column)
  "Map a logical column index to pixel X using fixed char width."
  (declare (ignore text))
  (* (round (glyph-atlas-char-width atlas)) column))

(defun render-text-node (node root-transform atlas &optional override-color)
  (let* ((x0       (node-x node))
         (y0       (node-y node))          ; treat this as baseline
         (color    (or override-color (theme-color *default-theme* :text)))
         (text     (aref (node-children node) 0))
	 (editor   *current-editor*)
	 (layout   (editor-visual-lines editor))
	 (cw       (visual-layout-default-char-width layout)))

    (let ((pen-x x0))
      (loop for i from 0 below (length text)
            for ch = (char text i)
            do
            (let ((glyph (glyph-atlas-get-glyph atlas ch)))
              (when glyph
                (let* ((gx (+ x0 (* i cw) (glyph-xoff glyph)))
                       (gy (+ y0 (glyph-yoff glyph))) ; yoff already includes bearing
                       (w  (glyph-w  glyph))
                       (h  (glyph-h  glyph)))
                  (multiple-value-bind (tx ty)
                      (apply-transform root-transform gx gy)
                    ;; pixel snapping
                    (setf tx (floor tx))
                    (setf ty (floor ty))

                    (let* ((u0 (sf (glyph-u0 glyph)))
                           (v0 (sf (glyph-v0 glyph)))
                           (u1 (sf (glyph-u1 glyph)))
                           (v1 (sf (glyph-v1 glyph))))
                      ;; ... same GL code, but use snapped tx/ty and w/h ...
                      (gl:use-program *shader-program*)
                      (gl:active-texture :texture0)
                      (gl:bind-texture :texture-2d (glyph-atlas-texture-id atlas))
                      (gl:uniformi (gl:get-uniform-location *shader-program* "uUseSolid") 0)

                      (destructuring-bind (r g b a)
                          (or override-color
                              (theme-color *default-theme* :text))
                        (gl:uniformf (gl:get-uniform-location *shader-program* "uColor")
                                     r g b a))

                      (gl:bind-vertex-array *vao*)
                      (gl:bind-buffer :array-buffer *vbo*)

                      (gl:with-gl-array (ga :float :count 24)
                        (let ((ptr (gl::gl-array-pointer ga)))
                          (flet ((setv (idx px py ux uy)
                                   (setf (cffi:mem-aref ptr :float (+ (* idx 4) 0)) (sf px))
                                   (setf (cffi:mem-aref ptr :float (+ (* idx 4) 1)) (sf py))
                                   (setf (cffi:mem-aref ptr :float (+ (* idx 4) 2)) (sf ux))
                                   (setf (cffi:mem-aref ptr :float (+ (* idx 4) 3)) (sf uy))))
                            ;; tri 1
                            (setv 0 tx        ty        u0 v0)
                            (setv 1 (+ tx w)  ty        u1 v0)
                            (setv 2 tx        (+ ty h)  u0 v1)
                            ;; tri 2
                            (setv 3 (+ tx w)  ty        u1 v0)
                            (setv 4 (+ tx w)  (+ ty h)  u1 v1)
                            (setv 5 tx        (+ ty h)  u0 v1)))
                        (gl:buffer-data :array-buffer :dynamic-draw ga)

			#|
			(when (= i (1- (length text)))
			  (format t
				  "~&LAST GLYPH char=~A gx=~A tx=~A~%"
				  ch gx tx))
			|#
                        (gl:draw-arrays :triangles 0 6)))))

                ;; advance pen
                (incf pen-x (glyph-xadv glyph))))))))

(defun render-ui-text-node (node root-transform atlas &optional override-color)
  (render-text-node node root-transform atlas
                    (or override-color
                        (theme-color *default-theme* "ui-text"))))


(defun render-ui-modal-text-node (node root-transform atlas &optional override-color)
  (render-text-node node root-transform atlas
                    (or override-color
                        (theme-color *default-theme* "ui-modal-text"))))
