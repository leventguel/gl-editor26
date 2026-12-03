(defpackage :gl-editor.render.render-node
  (:use :cl
        :gl-editor.core.config
        :gl-editor.core.transform
        :gl-editor.core.gl-init
        :gl-editor.fonts.glyph-atlas
        :gl-editor.core.nodes
        :gl-editor.core.geometry
        :gl-editor.core.math-engine.nodes
        :gl-editor.render.render-math)

  (:import-from :gl
                :uniformi
                :uniformf
                :bind-vertex-array
                :bind-buffer
                :buffer-data
                :draw-arrays
                :use-program)

  ;; documnent structure
  (:import-from :gl-editor.core.document
		:string->document-line
		:document-line-text
		:document-line-math
		:document-line-segments
		:text-segment
		:text-segment-text
		:math-segment
		:math-segment-ast
		:document-line-segment-count)

  ;; colors
  (:import-from :gl-editor.core.colors
                :theme-color
                :*default-theme*)

  ;; GL
  (:import-from :gl-editor.core.gl-init
                :*shader-program*
                :*vao*
                :*vbo*)

  ;; editor state
  (:import-from :gl-editor.core.editor.editor-state
                :editor-cursor-visible-p
                :editor-selection-mode
                :editor-wrap-mode
                :editor-viewport
                :editor-viewport-x
                :editor-viewport-y
                :editor-viewport-width
                :editor-viewport-height
                :editor-selection-active-p
                :editor-visual-lines
                :editor-vertical-col
                :editor-vertical-start-line
                :editor-vertical-end-line
                :editor-rect-end-x-per-row)

  ;; visual layout
  (:import-from :gl-editor.core.state-dependents.visual-lines
                :visual-layout-fragments
                :visual-layout-char-width
                :visual-layout-line-height
                :visual-fragment-logical-line
                :visual-fragment-logical-start
                :visual-fragment-logical-end
		:visual-fragment-segment
                :visual-fragment-v-col-start
                :visual-fragment-v-col-end
                :visual-fragment-v-row)

  ;; canonical current geometry
  (:import-from :gl-editor.canonical-helpers.logical-geometry-helpers
                :extract-current-geometry)
  ;; canonical
  (:import-from :gl-editor.canonical.canonical
                :canonical-selection
                :canonical-selection-active-p
                :canonical-selection-logical-start
                :canonical-selection-logical-end)

  ;; selection helpers (ONLY the ones actually used)
  (:import-from :gl-editor.selection.selection
                :sync-editor->canonical
                :sync-canonical->editor
                :selection-active-p
                :selection-bounds-logical
                :selection-bounds-visual
                :selection-bounds-vertical)

  ;; canonical helpers
  (:import-from :gl-editor.canonical-helpers.canonical-helpers
                :%set-logical-cursor-canonical)


  ;; vertical overlay cleanup
  (:import-from :gl-editor.selection.selection-controller
                :end-vertical-overlay)

  ;; text rendering
  (:import-from :gl-editor.render.render-text
                :text-column->pixel-x
                :render-text-node
                :render-ui-text-node
                :render-ui-modal-text-node)

  (:export :render-selection :draw-colored-quad :render-node-tree :render-cursor-node))

(in-package :gl-editor.render.render-node)


;;; ------------------------------------------------------------
;;; Selection rendering
;;; ------------------------------------------------------------
(defun sf (x) (coerce x 'single-float))


(defun render-selection (editor nodes root-transform atlas)


  ;; Guard: null instances
  (let ((geom (extract-current-geometry editor)))
    (when (null geom)
      (return-from render-selection nil))
    (let ((w (selection-geometry-width geom))
          (h (selection-geometry-height geom)))
      (when (or (null w) (null h))
        (return-from render-selection nil))))


  ;; Guard: vertical mode but no geometry → skip rendering
  (when (and (eq (editor-selection-mode editor) :vertical)
             (or (null (editor-vertical-col editor))
                 (null (editor-vertical-start-line editor))
                 (null (editor-vertical-end-line editor))))
    (return-from render-selection nil))


  (when (selection-active-p editor)
    (let ((mode   (editor-selection-mode editor))
          (layout (editor-visual-lines editor)))


      (cond
        ;; ============================================================
        ;; VISUAL RECTANGULAR SELECTION (already correct)
        ;; ============================================================
        ((eq mode :visual-rectangular)
         (multiple-value-bind (vy0 vy1 vx0 vx1)
             (selection-bounds-visual editor)
           (let ((frags     (visual-layout-fragments layout)))
             (loop for node across nodes do
		   (when (eq (node-type node) :text)
                     (multiple-value-bind (tx ty)
			 (apply-transform root-transform (node-x node) (node-y node))
                       (let* ((vindex (truncate (/ ty (node-height node)))))
			 (loop for frag across frags do
			       (when (and (= (visual-fragment-v-row frag) vindex)
					  (>= vindex vy0)
					  (<= vindex vy1))
				 (let ((segment    (visual-fragment-segment frag)))
				   (typecase segment
				     (text-segment
				      (let* ((text        (text-segment-text segment))
					     (frag-len    (length text))
					     (local-start (max vx0 0))
					     (local-end   (min vx1 frag-len)))
					(when (< local-start local-end)
					  (let* ((x0-off (text-column->pixel-x atlas text local-start))
						 (x1-off (text-column->pixel-x atlas text local-end))
						 (x0-px  (+ tx x0-off))
						 (x1-px  (+ tx x1-off))
						 (y-px   (- ty (glyph-atlas-ascent atlas)))
						 (h      (node-height node))
						 (fill-selection
						  (destructuring-bind (r g b a)
						      (theme-color *default-theme* :selection)
						    (draw-colored-quad x0-px y-px (- x1-px x0-px) h r g b a)))
						 (top-edge-selection
						  (destructuring-bind (r g b a)
						      (theme-color *default-theme* :selection)
						    (draw-colored-quad x0-px y-px (- x1-px x0-px) 1.0 r g b a)))
						 (bottom-edge-selection
						  (destructuring-bind (r g b a)
						      (theme-color *default-theme* :selection)
						    (draw-colored-quad x0-px (+ y-px (- h 1.0)) (- x1-px x0-px) 1.0 r g b a))))
					    ;; fill
					    fill-selection
					    ;; top edge
					    top-edge-selection
					    ;; bottom edge
					    bottom-edge-selection
					    )))))))))))))))


        ;; ============================================================
        ;; LOGICAL SELECTION (linear + rectangular + ladder + vertical)
        ;; ============================================================
        (t
         (let ((frags (visual-layout-fragments layout)))

           (cond
             ;; --------------------------------------------------------
             ;; RECTANGULAR + WRAP → visual rectangular rendering (FIXED)
             ;; --------------------------------------------------------
             ((and (eq mode :rectangular)
                   (editor-wrap-mode editor))
              (multiple-value-bind (vy0 vy1 vx0 vx1)
                  (selection-bounds-visual editor)
		;; treat vx1 as EXCLUSIVE
		(let ((vx-min (min vx0 vx1))
                      (vx-max (max vx0 vx1)))
                  (loop for node across nodes do
			(when (eq (node-type node) :text)
			  (multiple-value-bind (tx ty)
                              (apply-transform root-transform (node-x node) (node-y node))
			    (let* ((vindex (truncate (/ ty (node-height node)))))
                              ;; iterate over ALL fragments on this visual row
                              (loop for frag across frags do
				    (when (and (= (visual-fragment-v-row frag) vindex)
                                               (>= vindex vy0)
                                               (<= vindex vy1))
				      (let ((segment (visual-fragment-segment frag)))
					(typecase segment
					  (text-segment
					   (let* ((v-start (visual-fragment-v-col-start frag))
						  (v-end   (visual-fragment-v-col-end   frag))
						  ;; clip [vx-min, vx-max) to [v-start, v-end)
						  (clip-start (max vx-min v-start))
						  (clip-end   (min vx-max v-end))
						  ;; convert to local indices
						  (local-start (- clip-start v-start))
						  (local-end   (- clip-end   v-start))
						  (text        (text-segment-text segment))
						  (len         (length text)))
					     ;; guard: non-empty, within text
					     (when (and (>= local-start 0)
							(<  local-start len)
							(>  local-end   local-start))
					       (let* ((x0-off (text-column->pixel-x atlas text local-start))
						      (x1-off (text-column->pixel-x atlas text local-end))
						      (x0-px  (+ tx x0-off))
						      (x1-px  (+ tx x1-off))
						      (y-px   (- ty (glyph-atlas-ascent atlas)))
						      (h      (node-height node))
						      (fill-selection
						       (destructuring-bind (r g b a)
							   (theme-color *default-theme* :selection)
							 (draw-colored-quad x0-px y-px (- x1-px x0-px) h r g b a)))
						      (top-edge-selection
						       (destructuring-bind (r g b a)
							   (theme-color *default-theme* :selection)
							 (draw-colored-quad x0-px y-px (- x1-px x0-px) 1.0 r g b a)))
						      (bottom-edge-selection
						       (destructuring-bind (r g b a)
							   (theme-color *default-theme* :selection)
							 (draw-colored-quad x0-px (+ y-px (- h 1.0)) (- x1-px x0-px) 1.0 r g b a))))
						 ;; fill
						 fill-selection
						 ;; top edge
						 top-edge-selection
						 ;; bottom edge
						 bottom-edge-selection
						 )))))))))))))))


             ;; --------------------------------------------------------
             ;; VERTICAL + WRAP → visual vertical rendering
             ;; --------------------------------------------------------
             ((and (eq mode :vertical)
                   (editor-wrap-mode editor))
              ;;(when (eq (editor-selection-mode editor) :vertical)
              ;;(end-vertical-overlay editor))


              (multiple-value-bind (vy0 vy1 vx)
                  (selection-bounds-vertical editor)
                (loop for node across nodes do
                      (when (eq (node-type node) :text)
			(multiple-value-bind (tx ty)
                            (apply-transform root-transform (node-x node) (node-y node))
			  (let* ((vindex (truncate (/ ty (node-height node)))))
                            (loop for frag across frags do
				  (when (and (= (visual-fragment-v-row frag) vindex)
					     (>= vindex vy0)
					     (<= vindex vy1))
				    (let* ((v-start    (visual-fragment-v-col-start frag))
					   (v-end      (visual-fragment-v-col-end   frag))
					   (clip-start (max vx v-start))
					   (clip-end   (min (1+ vx) v-end)))
				      (when (> clip-end clip-start)
					(let ((segment (visual-fragment-segment frag)))
					  (typecase segment
					    (text-segment
					     (let* ((local-start (- clip-start v-start))
						    (local-end   (- clip-end   v-start))
						    (text        (text-segment-text segment))
						    (len         (length text)))
					       (when (and (>= local-start 0)
							  (<= local-end len)
							  (> local-end local-start))
						 (let* ((x0-off (text-column->pixel-x atlas text local-start))
							(x1-off (text-column->pixel-x atlas text local-end))
							(x0-px  (+ tx x0-off))
							(x1-px  (+ tx x1-off))
							(y-px   (- ty (glyph-atlas-ascent atlas)))
							(h      (node-height node))
							(fill-selection
							 (destructuring-bind (r g b a)
							     (theme-color *default-theme* :selection)
							   (draw-colored-quad x0-px y-px (- x1-px x0-px) h r g b a)))
							(top-edge-selection
							 (destructuring-bind (r g b a)
							     (theme-color *default-theme* :selection)
							   (draw-colored-quad x0-px y-px (- x1-px x0-px) 1.0 r g b a)))
							(bottom-edge-selection
							 (destructuring-bind (r g b a)
							     (theme-color *default-theme* :selection)
							   (draw-colored-quad x0-px (+ y-px (- h 1.0)) (- x1-px x0-px) 1.0 r g b a))))
						   ;; fill
						   fill-selection
						   ;; top edge
						   top-edge-selection
						   ;; bottom edge
						   bottom-edge-selection
						   ))))))))))))
			(end-vertical-overlay editor)))))


             ;; --------------------------------------------------------
             ;; LADDER-RECTANGULAR + WRAP → visual ladder rendering
             ;; --------------------------------------------------------
             ((and (eq mode :ladder-rectangular)
                   (editor-wrap-mode editor))
              ;; unchanged from your ladder logic
              (multiple-value-bind (vy0 vy1 vx0 vx1)
                  (selection-bounds-visual editor)
                (let ((per-row (editor-rect-end-x-per-row editor)))
                  (loop for node across nodes do
			(when (eq (node-type node) :text)
			  (multiple-value-bind (tx ty)
                              (apply-transform root-transform (node-x node) (node-y node))
                            (let* ((vindex (truncate (/ ty (node-height node)))))
                              (loop for frag across frags do
				    (when (and (= (visual-fragment-v-row frag) vindex)
					       (>= vindex vy0)
					       (<= vindex vy1))
				      (let* ((v-start   (visual-fragment-v-col-start frag))
					     (v-end     (visual-fragment-v-col-end   frag))
					     (row-width (cdr (assoc vindex per-row)))
					     (clip-start (max vx0 v-start))
					     (clip-end   (min row-width v-end)))
					(let ((segment (visual-fragment-segment frag)))
					  (typecase segment
					    (text-segment
					     (when (> clip-end clip-start)
					       (let* ((local-start (- clip-start v-start))
						      (local-end   (- clip-end   v-start))
						      (text        (text-segment-text segment))
						      (len         (length text)))
						 (when (and (>= local-start 0)
							    (<= local-end len)
							    (> local-end local-start))
						   (let* ((x0-off (text-column->pixel-x atlas text local-start))
							  (x1-off (text-column->pixel-x atlas text local-end))
							  (x0-px  (+ tx x0-off))
							  (x1-px  (+ tx x1-off))
							  (y-px   (- ty (glyph-atlas-ascent atlas)))
							  (h      (node-height node))
							  (fill-selection
							   (destructuring-bind (r g b a)
							       (theme-color *default-theme* :selection)
							     (draw-colored-quad x0-px y-px (- x1-px x0-px) h r g b a)))
							  (top-edge-selection
							   (destructuring-bind (r g b a)
							       (theme-color *default-theme* :selection)
							     (draw-colored-quad x0-px y-px (- x1-px x0-px) 1.0 r g b a)))
							  (bottom-edge-selection
							   (destructuring-bind (r g b a)
							       (theme-color *default-theme* :selection)
							     (draw-colored-quad x0-px (+ y-px (- h 1.0)) (- x1-px x0-px) 1.0 r g b a))))
						     ;; fill
						     fill-selection
						     ;; top edge
						     top-edge-selection
						     ;; bottom edge
						     bottom-edge-selection
						     )))))))))))))))))




             ;; --------------------------------------------------------
             ;; ALL OTHER MODES → existing logical rendering
             ;; --------------------------------------------------------
             (t
              (multiple-value-bind (y0 y1 x0 x1)
                  (selection-bounds-logical editor)
                (loop for node across nodes do
                      (when (eq (node-type node) :text)
			(multiple-value-bind (tx ty)
                            (apply-transform root-transform (node-x node) (node-y node))
			  (let* ((vindex (truncate (/ ty (node-height node)))))
                            (loop for frag across frags do
				  (when (= (visual-fragment-v-row frag) vindex)
				    (let* ((ly         (visual-fragment-logical-line frag))
					   (frag-start (visual-fragment-logical-start frag))
					   (frag-end   (visual-fragment-logical-end   frag)))
				      (when (and (>= ly y0) (<= ly y1))
					(multiple-value-bind (line-x0 line-x1)
					    (cond
					      ((eq mode :rectangular)
					       (values x0 x1))
					      ((eq mode :vertical)
					       (values x0 (1+ x0)))
					      ((= y0 y1)
					       (values x0 x1))
					      ((= ly y0)
					       (values x0 most-positive-fixnum))
					      ((= ly y1)
					       (values 0  x1))
					      (t
					       (values 0 most-positive-fixnum)))
					  (let* ((sel-start (max line-x0 frag-start))
						 (sel-end   (min line-x1 frag-end)))
					    (when (< sel-start sel-end)
					      (let ((segment (visual-fragment-segment frag)))
						(typecase segment
						  (text-segment
						   (let* ((text        (text-segment-text segment))
							  (len         (length text))
							  (local-start (max 0 (- sel-start frag-start)))
							  (local-end   (min len (- sel-end frag-start)))
							  (x0-off      (text-column->pixel-x atlas text local-start))
							  (x1-off      (text-column->pixel-x atlas text local-end))
							  (x0-px       (+ tx x0-off))
							  (x1-px       (+ tx x1-off))
							  (y-px        (- ty (glyph-atlas-ascent atlas)))
							  (h           (node-height node))
							  (fill-selection
							   (destructuring-bind (r g b a)
							       (theme-color *default-theme* :selection)
							     (draw-colored-quad x0-px y-px (- x1-px x0-px) h r g b a)))
							  (top-edge-selection
							   (destructuring-bind (r g b a)
							       (theme-color *default-theme* :selection)
							     (draw-colored-quad x0-px y-px (- x1-px x0-px) 1.0 r g b a)))
							  (bottom-edge-selection
							   (destructuring-bind (r g b a)
							       (theme-color *default-theme* :selection)
							     (draw-colored-quad x0-px (+ y-px (- h 1.0)) (- x1-px x0-px) 1.0 r g b a))))
						     ;; fill
						     fill-selection
						     ;; top edge
						     top-edge-selection
						     ;; bottom edge
						     bottom-edge-selection
						     ))))))))))))))))))))))))


;;; ------------------------------------------------------------
;;; Quad drawing
;;; ------------------------------------------------------------


(defun draw-colored-quad (x y w h r g b a)
  (gl:use-program *shader-program*)
  (gl:uniformi (gl:get-uniform-location *shader-program* "uUseSolid") 1)
  (gl:uniformf (gl:get-uniform-location *shader-program* "uColor") r g b a)


  (let* ((verts (list
                 (sf x)        (sf y)
                 (sf (+ x w))  (sf y)
                 (sf x)        (sf (+ y h))
                 (sf (+ x w))  (sf y)
                 (sf (+ x w))  (sf (+ y h))
                 (sf x)        (sf (+ y h)))))
    (gl:bind-vertex-array *vao*)
    (gl:bind-buffer :array-buffer *vbo*)


    (gl:with-gl-array (ga :float :count 24)
      (let ((ptr (gl::gl-array-pointer ga)))
        (loop for i from 0 below 6
              for vx = (nth (* i 2) verts)
              for vy = (nth (1+ (* i 2)) verts)
              do
              (setf (cffi:mem-aref ptr :float (+ (* i 4) 0)) (float vx))
              (setf (cffi:mem-aref ptr :float (+ (* i 4) 1)) (float vy))
              (setf (cffi:mem-aref ptr :float (+ (* i 4) 2)) 0.0)
              (setf (cffi:mem-aref ptr :float (+ (* i 4) 3)) 0.0)))
      (gl:buffer-data :array-buffer :dynamic-draw ga)
      (gl:draw-arrays :triangles 0 6))))


;;; ------------------------------------------------------------
;;; Node tree rendering
;;; ------------------------------------------------------------


(defun render-node-tree (nodes atlas root-transform editor &optional override-color)


  ;; 1) selection first
  (render-selection editor nodes root-transform atlas)


  ;; 2) split nodes into editor vs UI
  (let ((editor-nodes nil)
        (ui-nodes nil))
    (loop for node across nodes do
	  (case (node-type node)
            ((:ui-text :ui-modal-text)
             (push node ui-nodes))
            (t
             (push node editor-nodes))))


    ;; 3) render editor nodes (background, text, cursor, math, etc.)
    (dolist (node (reverse editor-nodes))
      (render-single-node node atlas root-transform editor override-color))


    ;; 4) render UI nodes on top
    (dolist (node (reverse ui-nodes))
      (render-single-node node atlas root-transform editor override-color))))


(defun render-single-node (node atlas root-transform editor &optional override-color)
  (multiple-value-bind (tx ty)
      (apply-transform root-transform (node-x node) (node-y node))
    (let* ((layout           (editor-visual-lines editor))
           (char-width       (visual-layout-char-width layout))
           (menu-h           (round (glyph-atlas-line-height *atlas*)))
           (status-h         (round (* 2 (glyph-atlas-line-height *atlas*))))
           (scrollbar-height *scrollbar-height*)
           (scrollbar-width  *scrollbar-width*)
           (vp               (editor-viewport editor))
           (editor-top       (editor-viewport-y vp))
           (editor-bottom    (+ editor-top (editor-viewport-height vp)))
           (editor-left      (editor-viewport-x vp))
           (editor-right     (+ editor-left (editor-viewport-width vp)))
           (w                (node-width node))
           (our-color        (or override-color
                                 (theme-color *default-theme* :text))))

      (case (node-type node)

        ;; line background
	#|
	(:line
         (let* ((line-w (node-width node))
                (line-h (node-height node))
                (children (node-children node))
                (text-node (and (> (length children) 0)
                                (aref children 0)))
                (text-w   (if text-node
                              (node-width text-node)
                              0)))
           (destructuring-bind (r g b a)
               (theme-color *default-theme* "line-background")
             (draw-colored-quad tx ty text-w line-h r g b a))
           (when (< text-w line-w)
             (destructuring-bind (r g b a)
                 (theme-color *default-theme* "extended-whitespace")
               (draw-colored-quad (+ tx text-w) ty
                                  (- line-w text-w) line-h
                                  r g b a)))))
	|#

	(:line
         (let* ((children (node-children node)) ; <-- This list contains ALL fragments!
                ;; 1. Calculate total width by summing all fragment widths
                (total-content-width 0)
                (first-child nil))
           
           ;; Loop through every child to calculate the true occupied width and track the first element
           (loop for child across children do
                 ,total-content-width   (+ total-content-width (node-width child)) ; Sum up all widths!
                 ,first-child          (if (null first-child) child first-child))
	 
         ;; 2. Draw the background quad using the calculated TOTAL width
         (let* ((line-w total-content-width)  ; <-- USE THE SUMMED WIDTH HERE!
                (line-h (node-height node))
                (tx (node-x node)) ; Start X remains the same
                (ty (node-y node)))
           ;; Draw background quad spanning from start to end of all content.
             (destructuring-bind (r g b a)
                 (theme-color *default-theme* "line-background")
               (draw-colored-quad tx ty line-w line-h r g b a)))
	 
         ;; 3. Draw the individual fragments sequentially on top of the correct background.
         (dolist (child children)
	   ;; We need to extract this logic into its own helper function!
           (render-single-node-fragment child root-transform atlas our-color))))
	 
         ;; editor text
         (:text
         (render-text-node node root-transform atlas our-color))

        ;; UI text
        (:ui-text
         (render-ui-text-node node root-transform atlas
                              (theme-color *default-theme* :ui-text)))

        ;; modal text
        (:ui-modal-text
         (render-ui-modal-text-node node root-transform atlas
                                    (theme-color *default-theme* :ui-modal-text)))

        ;; cursor
        (:cursor
         (when (editor-cursor-visible-p editor)
           (render-cursor-node node root-transform atlas
                               (theme-color *default-theme* :cursor))))

        ;; math
        (:math
	 (let ((child-transform (translate root-transform (node-x node) (node-y node))))
	   (render-math-node node child-transform atlas our-color)))

        (t nil))

      ;; recurse into children (unchanged)
      (let ((children (node-children node)))
        (unless (member (node-type node) '(:text :ui-text :ui-modal-text :math #|:cursor|#))
          (when (> (length children) 0)
            (render-node-tree children atlas root-transform editor))))))
  )

;;; ------------------------------------------------------------
;;; Cursor rendering
;;; ------------------------------------------------------------

#+(or)
(defun render-cursor-node (node root-transform atlas &optional override-color)
  (multiple-value-bind (tx ty)
      (apply-transform root-transform (node-x node) (node-y node))
    (let ((w (sf 2.0))
          (h (sf (node-height node)))
          (my-cursor (theme-color *default-theme* :cursor)))
      (destructuring-bind (r g b a)
          my-cursor
        (draw-colored-quad tx ty w h r g b a)))))


(defun render-cursor-node (node root-transform atlas &optional override-color)
  (let* ((cursor-x (node-x node))
         (cursor-y (node-y node))
         (cursor-w 2.0)
         (cursor-h (- (glyph-atlas-ascent atlas)
                      (glyph-atlas-descent atlas))))
    (multiple-value-bind (tx ty)
        (apply-transform root-transform cursor-x cursor-y)
      (setf tx (floor tx))
      (setf ty (floor ty))
      (destructuring-bind (r g b a)
          (theme-color *default-theme* :cursor)
        (draw-colored-quad tx ty cursor-w cursor-h r g b a)))))

#+(or)
(defun render-cursor-node (node root-transform atlas &optional override-color)
  (let* ((x0 (node-x node))
         (y0 (node-y node))                  ; top of line
         (baseline (+ y0 (glyph-atlas-ascent atlas)))
         (cursor-x x0)
         ;;(cursor-y baseline)                   ; baseline, not top
         (cursor-y y0)
         (cursor-w 2.0)                        ; thin bar
         (cursor-h (- (glyph-atlas-ascent atlas)
                      (glyph-atlas-descent atlas))))
    (multiple-value-bind (tx ty)
        (apply-transform root-transform cursor-x cursor-y)
      (setf tx (floor tx))
      (setf ty (floor ty))
      (destructuring-bind (r g b a)
          (theme-color *default-theme* :cursor)
        (draw-colored-quad tx ty cursor-w cursor-h r g b a)))))
