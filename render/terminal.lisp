(defpackage :gl-editor.render.terminal
  (:use :cl
        :gl-editor.core.colors
        :gl-editor.core.config
        :gl-editor.core.transform
        :gl-editor.core.nodes
        :gl-editor.core.editor.editor-state)
  (:import-from :gl-editor.fonts.glyph-atlas
                :glyph-atlas
		:glyph-atlas-ascent
                :glyph-atlas-line-height)
  (:import-from :gl-editor.core.terminal.terminal-state
		:terminal-active-p
		:terminal-lines
		:terminal-input-line
		:terminal-scroll-x
		:terminal-scroll-y
		:terminal-viewport
		:terminal-viewport-x
		:terminal-viewport-y
		:terminal-viewport-height
		:terminal-viewport-width)
  (:import-from :gl-editor.render.render-node
                :draw-colored-quad)
  (:import-from :gl-editor.render.render-text
                :text-width
                :render-ui-text-node)
  (:export :draw-terminal-panel))

(in-package :gl-editor.render.terminal)

(defun draw-terminal-panel (editor atlas)
  (let* ((ts (editor-terminal editor))
         (active (terminal-active-p ts)))

    (when active
      (let* ((ascent       (round (glyph-atlas-ascent atlas)))
	     (vp           (terminal-viewport ts))
             (x            (terminal-viewport-x ts))
             (y            (terminal-viewport-y ts))
             (w            (terminal-viewport-width ts))
             (h            (terminal-viewport-height ts))

             ;; scroll offsets
             (sx           (terminal-scroll-x ts))
             (sy           (terminal-scroll-y ts))

             ;; terminal content
             (lines        (terminal-lines ts))
             (input        (terminal-input-line ts))

             ;; metrics
             (line-height  (round (glyph-atlas-line-height atlas)))
             (visible-rows (floor (/ h line-height)))
             (tform        (make-identity-transform)))

        ;; ------------------------------------------------------------
        ;; Background
        ;; ------------------------------------------------------------
        (destructuring-bind (r g b a)
            (theme-color *default-theme* :ui-terminal-background)
          (draw-colored-quad x y w h r g b a))

        ;; ------------------------------------------------------------
        ;; Scrollback lines
        ;; ------------------------------------------------------------
        (loop for row from 0 below visible-rows
              for idx = (+ sy row)
              when (< idx (length lines))
              do (let* ((text (aref lines idx))
                        (node (make-node
                               :x (+ x *ui-padding-x*)
                               :y (+ y (* row line-height) ascent)
                               :children (vector text))))
                   (render-ui-text-node
                    node tform atlas
                    (theme-color *default-theme* :ui-terminal-text))))

        ;; ------------------------------------------------------------
        ;; Input line (bottom)
        ;; ------------------------------------------------------------
        (let* ((prompt "> ")
	       (display-text
		(concatenate 'string prompt input))
	       (input-y (+ y (- h line-height) ascent))
               (node (make-node
                      :x (+ x *ui-padding-x*)
                      :y input-y
                      :children (vector display-text))))
          (render-ui-text-node
           node tform atlas
           (theme-color *default-theme* :ui-terminal-input)))

        ;; ------------------------------------------------------------
        ;; Cursor (terminal input cursor)
        ;; ------------------------------------------------------------
        (when (editor-cursor-visible-p editor)
          (let* ((prompt "> ")
		 (cursor-x (+ x *ui-padding-x*
			      (text-width atlas prompt)
                              (text-width atlas input)))
                 (cursor-y (+ y (- h line-height)))
                 (cursor-w 2)
                 (cursor-h line-height))
            (destructuring-bind (cr cg cb ca)
                (theme-color *default-theme* :cursor)
              (draw-colored-quad cursor-x cursor-y cursor-w cursor-h
                                 cr cg cb ca))))))))

