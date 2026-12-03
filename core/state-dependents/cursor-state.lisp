(defpackage :gl-editor.core.state-dependents.cursor-state
  (:use :cl :gl-editor.core.config :gl-editor.fonts.glyph-atlas)

  ;; node accessors (new node tree)
  (:import-from :gl-editor.core.nodes :node-x :node-y)

    ;; document
  (:import-from :gl-editor.core.document
		:boundary
		:make-boundary
		:boundary-type

		:internal-boundary
		:make-internal-boundary
		:internal-boundary-boundary-type
		:internal-boundary-kind
		:internal-boundary-owner
		:internal-boundary-target-node

		:document-line
		:make-document-line
		:document-line-segments
		:document-position
		:make-document-position
		:document-position-line
		:document-position-logical-column
		:document-position-anchor
		:document-position-kind

		:segment
		:make-segment
		:segment-type

		;; segment-boundary
		#:segment-boundary
		#:make-segment-boundary
		#:segment-boundary-type
		
		;; intra-segment-boundary
		#:intra-segment-boundary
		#:make-intra-segment-boundary
		#:intra-segment-boundary-type
		#:intra-segment-boundary-boundary-type
		#:intra-segment-boundary-kind
		#:intra-segment-boundary-owner
		#:intra-segment-boundary-target-node

		:text-segment
		:make-text-segment
		:text-segment-text

		:math-segment
		:make-math-segment
		:math-segment-source
		:math-segment-ast
		:math-segment-caret

		:math-anchor
		:make-math-anchor
		:math-anchor-node
		:math-anchor-region
		:math-anchor-offset
		:math-anchor-role

		:string->document-line
		:document-line-text
		:document-line-math
		:document-line-segment-count
		)
  
  ;; buffer
  (:import-from :gl-editor.core.buffer.buffer-core
		;; NEW API
		:buffer
		:buffer-line
		:buffer-line-count
		:buffer-max-line-length
		:buffer-offset->flat)

  ;; search
  (:import-from :gl-editor.core.search.search-ui
		:editor-search-state-ui-state
		:search-ui-state-replace-offset)


    ;; caret sites
  (:import-from :gl-editor.core.math-engine.caret-sites
		:math-caret
		:make-math-caret
		:math-caret-node
		:math-caret-offset
		:math-caret-pixel-x
		:math-caret-pixel-y
		:math-caret-site
		:make-math-caret-site
		:math-caret-site-offset
		:math-caret-site-pixel-x
		:math-caret-site-pixel-y
		:math-caret-site-region
		:math-caret-site-left
		:math-caret-site-right
		:math-caret-site-up
		:math-caret-site-down
		:translate-caret-sites
		:offset-caret-sites
		)
  
  ;; editor accessors
  (:import-from :gl-editor.core.editor.editor-state
		:editor-selection-active-p
		:editor-selection-mode
		:editor-selection-start-x
		:editor-selection-start-y
		:editor-selection-end-x
		:editor-selection-end-y
		:editor-selection-start-vx
		:editor-selection-start-vy
		:editor-selection-end-vx
		:editor-selection-end-vy
		:editor-cursor-x
		:editor-cursor-y
		:editor-cursor-node
		:editor-cursor-boundary
		:editor-visual-lines
		:editor-buffer
		:editor-viewport
		:editor-viewport-x
		:editor-viewport-y
		:editor-viewport-width
		:editor-viewport-height
		:editor-scroll-x
		:editor-scroll-y
		:editor-cursor-boundary
		:editor-cursor-boundary-affinity
		:editor-cursor-mode
		:editor-cursor-geom
		:editor-cursor-mutation
		:editor-vertical-col
		:editor-vertical-start-line
		:editor-vertical-end-line
		:editor-status-message
		:editor-follow-cursor-p
		:editor-search-state)

  ;; visual layout API (new)
  (:import-from :gl-editor.core.state-dependents.visual-lines
		:fragment-delta
		:fragment-logical->source
		:fragment-source->logical
		:visual-y->v-row
		:visible-line-end
		
		:logical->visual
		:visual->logical
		:visual-row
		:visual-row-top
		:visual-row-ascent
		:visual-row-baseline
		:visual-row-descent
		:visual-row-bottom
		:visual-row-height
		:visual-row-fragment-indices
		:visual-fragment-v-row
		:visual-fragment-v-col-start
		:visual-fragment-v-col-end
		:visual-fragment-logical-line
		:visual-fragment-logical-start
		:visual-fragment-logical-end
		:visual-fragment-pos
		:visual-fragment-width
		:visual-fragment-frags-above
		:visual-fragment-frags-below
		:visual-fragment-baseline-offset
		:visual-fragment-segment
		:visual-layout
		:visual-layout-fragments
		:visual-layout-rows
		:visual-layout-line->rows
		:visual-layout-default-char-width
		:visual-layout-default-line-height
		:visual-layout-total-rows
		)

  ;; layout
  (:import-from :gl-editor.core.state-dependents.layout
		:text-fragment-at-boundary
		:fragments-at-position
		:fragment-caret-offset-x
		:fragment-caret-offset-y
		)
  
  (:export :cursor-pixel-x
	   :cursor-pixel-y
	   :sync-cursor-state
	   ))

(in-package :gl-editor.core.state-dependents.cursor-state)

(defun cursor-pixel-x (editor logical-line logical-col)
  (let* ((layout (editor-visual-lines editor))
         (frags  (visual-layout-fragments layout))
         (atlas  *atlas*)
	 (char-width
          (visual-layout-default-char-width layout))

	 (end (visible-line-end editor
				(editor-cursor-y editor)))
	 
	 (candidates
          (fragments-at-position
           frags
           logical-line
           logical-col))

	 #|
	 (frag
	  (or
	   (editor-cursor-boundary editor)
	   (find-if
	    (lambda (candidate)
	      (and (typep (visual-fragment-segment candidate)
			  'math-segment)
		   (= logical-col
		      (visual-fragment-logical-start candidate))))
	    candidates)
	   (first candidates)))
	 |#

	 #|
	 (frag
	  (or
	   (let ((boundary (editor-cursor-boundary editor)))
	     (when (and boundary
			(= logical-col
			   (visual-fragment-logical-start boundary))
			(= logical-line
			   (visual-fragment-logical-line boundary)))
	       boundary))
	   (find-if
	    (lambda (candidate)
	      (and (typep (visual-fragment-segment candidate)
			  'math-segment)
		   (= logical-col
		      (visual-fragment-logical-start candidate))))
	    candidates)
	   (first candidates)))
	 |#
	 
	 (frag
	      (or
	       ;; Preserve an active zero-width boundary.
	       (let ((boundary (editor-cursor-boundary editor)))
		 (when (and boundary
			    (= logical-col
			       (visual-fragment-logical-start boundary))
			    (= logical-line
			       (visual-fragment-logical-line boundary)))
		   boundary))
	       
	       ;; If we just left math, choose the appropriate text fragment.
	       (text-fragment-at-boundary
		candidates
		(editor-cursor-boundary-affinity editor)
		logical-col)
	       
	       ;; Normal preference for entering math at its start.
	       (find-if
		(lambda (candidate)
		  (and (typep (visual-fragment-segment candidate)
			      'math-segment)
		       (= logical-col
			  (visual-fragment-logical-start candidate))))
		candidates)

	       (first candidates)))
	 
	 )

    (if frag
	(progn
	(format t "~&CURSOR-PIXEL-X: vis-frag-pos=~A frag-caret-offset-x=~A logical-col=~A~%"
		(visual-fragment-pos frag)
		(fragment-caret-offset-x frag logical-col char-width atlas)
		logical-col)
	
        (+ (visual-fragment-pos frag)
           (fragment-caret-offset-x
            frag
            logical-col
            char-width
            atlas)))
        end)))

(defun cursor-pixel-y (editor logical-line logical-col)
  (let* ((layout (editor-visual-lines editor))
         (atlas  *atlas*)
	 (end (visible-line-end editor
				(editor-cursor-y editor)))
         (frag
           (find-if
            (lambda (frag)
              (and (= (visual-fragment-logical-line frag)
                      logical-line)
                   (>= logical-col
                       (visual-fragment-logical-start frag))
                   (<= logical-col
                       (visual-fragment-logical-end frag))))
            (visual-layout-fragments layout))))
    (if frag
        (fragment-caret-offset-y
         frag
         logical-col
         atlas)
        end)))

;;; ------------------------------------------------------------
;;; Internal helpers: clamping
;;; ------------------------------------------------------------

;;; ------------------------------------------------------------
;;; Base clamping: buffer bounds
;;; ------------------------------------------------------------
(defun %clamp-buffer-bounds (editor)
  (let* ((buf (editor-buffer editor)) (nlines (buffer-line-count buf))
	 ;; treat NIL cursor coords as 0
	 (x (or (editor-cursor-x editor) 0))
	 (y (or (editor-cursor-y editor) 0)))
    (cond ((= nlines 0)
	   (setf (editor-cursor-x editor) 0 (editor-cursor-y editor) 0))
	  (t
	   (let* ((cy (max 0 (min y (1- nlines))))
		  (line (buffer-line buf cy))
		  (len (length line))
		  (end (visible-line-end editor
					 (editor-cursor-y editor)))
		  (cx (max 0 (min x len))))
	     (setf (editor-cursor-x editor) cx
		   (editor-cursor-y editor) cy))))))

(defun %clamp-visual (editor)

  (let* ((x (editor-cursor-x editor))
         (y (editor-cursor-y editor))
         (end (visible-line-end editor y))

	 (layout (editor-visual-lines editor))

         (frag
          (find-if
           (lambda (f)
             (and (= (visual-fragment-logical-line f) y)
                  (>= x (visual-fragment-logical-start f))
                  (<= x (visual-fragment-logical-end f))))
           (visual-layout-fragments layout))))
    

    (when (>= x end)
      (format t "~&VISUAL CLAMP ~A -> ~A~%"
              x end)

      (setf (editor-cursor-x editor)
            end))))

;;; ------------------------------------------------------------
;;; Vertical geometry clamp
;;; ------------------------------------------------------------
(defun %clamp-vertical (editor)
  (when (eq (editor-selection-mode editor) :vertical)
    (let ((col (editor-vertical-col editor))
	  (y0 (editor-vertical-start-line editor))
	  (y1 (editor-vertical-end-line editor))
	  (cx (or (editor-cursor-x editor) 0))
	  (cy (or (editor-cursor-y editor) 0)))
      (when (and col y0 y1 (= cx col) (>= cy y0) (<= cy y1))
	;; clamp cursor inside vertical patch
	(setf (editor-cursor-x editor) col)
	(setf (editor-cursor-y editor) (max y0 (min cy y1)))))))

;;; ------------------------------------------------------------
;;; Cursor sync
;;; ------------------------------------------------------------
(defun sync-cursor-state (editor &key (mode :logical))
  
  ;;(format t "~&===== SYNC CURSOR =====~%")

  ;; 1. clamp to buffer
  (%clamp-buffer-bounds editor)

  ;; 2. clamp based on geometry
  (%clamp-vertical editor)

  ;; 3. clamp based on visual
;;  (%clamp-visual editor)
  
  ;; 3. map logical → visual
  (let ((cursor (editor-cursor-node editor)))
    (cond ((eq mode :logical)
	   (multiple-value-bind (vx vy)
	       (logical->visual
		editor
		(editor-cursor-y editor)
		(editor-cursor-x editor))

	     (format t
		     "~&CURSOR logical=(~A,~A) visual=(~A,~A)~%"
		     (editor-cursor-x editor)
		     (editor-cursor-y editor)
		     vx
		     vy)

	     (let* ((layout (editor-visual-lines editor))
		    (row (gethash vy (visual-layout-rows layout)))
		    (row-top (if row
				 (visual-row-top row)
				 0))
		    (char-width  (visual-layout-default-char-width  layout))
		    (line-height (visual-layout-default-line-height layout))
		    (cx (* vx char-width))
		    ;;(cy (* vy line-height)))
		    (cy row-top))
	       (setf (node-x cursor) cx
		     (node-y cursor) cy))))
	  ((eq mode :visual) nil)
	  (t
	   (error "Unknown cursor sync mode: ~A" mode))))
  ;; ------------------------------------------------------------
  ;; Scroll-follow-cursor (stable version)
  ;; ------------------------------------------------------------
  (when (and (editor-follow-cursor-p editor)
	     (not (eq (editor-cursor-mutation editor) :none)))
    
    (let* ((cursor (editor-cursor-node editor))
	   (buf (editor-buffer editor))
	   (vp (editor-viewport editor))
	   (layout (editor-visual-lines editor))
	   (char-w (visual-layout-default-char-width layout))
	   (line-h (visual-layout-default-line-height layout))
	   ;; visual cursor position
	   (vcx (floor (/ (node-x (editor-cursor-node editor)) char-w)))
	   ;;(vcy (floor (/ (node-y (editor-cursor-node editor)) line-h)))
	   (vcy (visual-y->v-row layout (node-y cursor)))
	   ;; viewport bounds
	   (sx (editor-scroll-x editor))
	   (sy (editor-scroll-y editor))
	   (total-cols (buffer-max-line-length buf))
	   (total-rows (visual-layout-total-rows layout))
	   (vp-cols (floor (/ (editor-viewport-width vp) char-w)))
	   (vp-rows (floor (/ (editor-viewport-height vp) line-h)))
	   (max-x (max 0 (- total-cols vp-cols)))
	   (max-y (max 0 (- total-rows vp-rows))))
      ;; vertical follow
      (cond ((< vcy sy)
	     (setf (editor-scroll-y editor) vcy))
	    ((>= vcy (+ sy vp-rows))
	     (setf (editor-scroll-y editor) (max 0 (1+ (- vcy vp-rows))))))
      ;; horizontal follow
      (cond ((< vcx sx)
	     (setf (editor-scroll-x editor) vcx))
	    ((>= vcx (+ sx vp-cols))
	     (setf (editor-scroll-x editor) (max 0 (1+ (- vcx vp-cols))))))
      ;; ⭐ FIX: update scrollbar travel range
      (setf (editor-scroll-x editor) (min (editor-scroll-x editor) max-x))
      (setf (editor-scroll-y editor) (min (editor-scroll-y editor) max-y))))
  ;; clear mutation
  (setf (editor-cursor-mutation editor) :none))
