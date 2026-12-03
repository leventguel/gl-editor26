(defpackage :gl-editor.render.search-bar
  (:use :cl
        :gl-editor.core.colors
        :gl-editor.core.config
        :gl-editor.core.transform
        :gl-editor.core.nodes
        :gl-editor.core.editor.editor-state)
  (:import-from :gl-editor.fonts.glyph-atlas
                :glyph-atlas
                :glyph-atlas-ascent
                :glyph-atlas-descent
                :glyph-atlas-line-height)
  (:import-from :gl-editor.core.search.search-ui
                :editor-search-state-ui-state
                :search-ui-state-active
                :search-ui-state-pattern
                :search-ui-state-replacement
                :search-ui-state-active-field)
  (:import-from :gl-editor.render.render-node
                :draw-colored-quad)
  (:import-from :gl-editor.render.render-text
                :text-width
                :render-ui-text-node)
  (:export :draw-search-bar))

(in-package :gl-editor.render.search-bar)

(defun draw-search-bar (editor atlas)
  (let* ((es (editor-search-state editor))
         (ui (editor-search-state-ui-state es))
         (active (search-ui-state-active ui)))

    (when active
      (let* ((ascent (glyph-atlas-ascent atlas))
	     (vp (editor-viewport editor))
             (pattern (search-ui-state-pattern ui))
             (replacement (search-ui-state-replacement ui))
             (line-height (round (glyph-atlas-line-height atlas)))
             (search-h line-height)
             (x (editor-viewport-x vp))
             (y (+ (editor-viewport-y vp) (editor-viewport-height vp) line-height))
             (header-h line-height)
             (header-y (- y header-h))
             (border-h 2)
             (bg-h (- search-h (* 2 border-h)))
             (total-w (+ x (editor-viewport-width vp) *scrollbar-width*))
             (search-w (/ total-w 2))
             (replace-w (/ total-w 2))
             (tform (make-identity-transform))
             (baseline (+ y border-h (/ bg-h 2) (- (/ line-height 2)))))

        ;; --- BORDERS ----------------------------------------------------------

        ;; HEADER TOP BORDER
        (destructuring-bind (br bg bb ba)
            (theme-color *default-theme* :ui-border-color)
          (draw-colored-quad x (- header-y border-h) total-w border-h br bg bb ba))

        ;; Labels background
        (destructuring-bind (lr lg lb la)
            (theme-color *default-theme* :ui-search-background)
          (draw-colored-quad x header-y total-w header-h lr lg lb la))

        ;; LABELS
        (let* ((header-center
                (+ header-y
                   (/ header-h 2)
                   (- (/ line-height 2))))
	       (header-baseline
		(+ header-center
		   (glyph-atlas-ascent atlas))))	  
          (let* ((search-label "Search")
                 (replace-label "Replace")
                 (search-label-w (text-width atlas search-label))
                 (replace-label-w (text-width atlas replace-label))

                 ;; centered X positions
                 (search-label-x (+ x (/ (- search-w search-label-w) 2)))
                 (replace-label-x (+ x search-w (/ (- replace-w replace-label-w) 2))))

          ;; Search label (centered)
          (render-ui-text-node
           (make-node :x search-label-x
                      :y header-baseline
                      :children (vector search-label))
           tform atlas (theme-color *default-theme* :ui-search-text))

          ;; --- SEPARATOR ------------------------------------------------------
          (destructuring-bind (br bg bb ba)
              (theme-color *default-theme* :ui-border-color)
            (draw-colored-quad
             (+ x search-w)          ;; separator X
             header-y                ;; separator Y
             1                       ;; separator width
             header-h                ;; separator height
             br bg bb ba))

          ;; Replace label (centered)
          (render-ui-text-node
           (make-node :x replace-label-x
                      :y header-baseline
                      :children (vector replace-label))
           tform atlas (theme-color *default-theme* :ui-search-text))))

        ;; --- BORDERS ----------------------------------------------------------
        ;; HEADER BOTTOM BORDER (above input fields)
        (destructuring-bind (hr hg hb ha)
            (theme-color *default-theme* :ui-border-color)
          ;; middle border
          (draw-colored-quad x (+ header-y header-h) total-w border-h hr hg hb ha))

        ;; --- BACKGROUND ------------------------------------------------------
        (destructuring-bind (r g b a)
            (theme-color *default-theme* :ui-search-background)
          ;;(draw-colored-quad x (+ y border-h) w bg-h r g b a)
          (draw-colored-quad x (+ y border-h) search-w bg-h r g b a) ;; left search background
          (draw-colored-quad (+ x search-w) (+ y border-h) replace-w bg-h r g b a) ;; right replacement background
          )

        ;; --- SEPARATOR ------------------------------------------------------
        (destructuring-bind (br bg bb ba)
            (theme-color *default-theme* :ui-border-color)
          (draw-colored-quad
           (+ x search-w)          ;; separator X
           (+ y border-h)          ;; separator Y
           1                       ;; separator width
           bg-h                    ;; separator height
           br bg bb ba))

        ;; --- TEXT -------------------------------------------------------------
        ;; Search
        (let* ((input-center
	       (+ y
		  border-h
		  (/ bg-h 2)
		  (- (/ line-height 2))))
	       
	      (input-baseline
	       (+ input-center
		  (glyph-atlas-ascent atlas)))
	      
	      (node (make-node
                     :x (+ x *ui-padding-x*)
                     :y input-baseline
                     :children (vector pattern))))
          (render-ui-text-node node tform atlas
                               (theme-color *default-theme* :ui-search-text)))

        ;; Replace
        (let* ((input-center
	       (+ y
		  border-h
		  (/ bg-h 2)
		  (- (/ line-height 2))))

	       (input-baseline
		(+ input-center
		   (glyph-atlas-ascent atlas)))
	       
	       (node (make-node
                      :x (+ x search-w *ui-padding-x*)
                      :y input-baseline
                      :children (vector replacement))))
          (render-ui-text-node node tform atlas
                               (theme-color *default-theme* :ui-search-text)))
	
        ;; cursor
        (when (editor-cursor-visible-p editor)
          (let* ((cursor-x
                  (if (eq (search-ui-state-active-field ui) :search)
                      (+ x *ui-padding-x* (text-width atlas pattern))
                      (+ x search-w *ui-padding-x*
                         (text-width atlas replacement))))
                 (cursor-y (+ y border-h))
                 (cursor-w 2)
                 (cursor-h line-height))
            (destructuring-bind (cr cg cb ca)
                (theme-color *default-theme* :cursor)
              (draw-colored-quad cursor-x cursor-y cursor-w cursor-h cr cg cb ca))))

        ;; bottom border (corrected!)
        (destructuring-bind (br bg bb ba)
            (theme-color *default-theme* :ui-border-color)
          (draw-colored-quad x (+ y bg-h border-h) total-w border-h br bg bb ba))))))
