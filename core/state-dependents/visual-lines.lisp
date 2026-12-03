(defpackage :gl-editor.core.state-dependents.visual-lines
  (:use :cl
	:gl-editor.core.config
	:gl-editor.fonts.glyph-atlas
	)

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
		#:segment-boundary-boundary-kind
		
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
		:math-segment-entry-boundary
		:math-segment-ast
		:math-segment-exit-boundary
		:math-segment-caret

		:segment-boundary
		:make-segment-boundary
		:segment-boundary-type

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

  ;; math-caret
  (:import-from :gl-editor.core.math-logic.math-caret
		#:math-segment-layout
		#:math-offset->site
		#:math-offset->pixel-x
		#:math-offset->pixel-y
		#:pixel->math-offset
		#:math-caret-y-positions
		#:next-math-caret-y
		#:caret-site-left
		#:caret-site-right
		#:caret-site-above
		#:caret-site-below
		#:find-nearest-site-in-region
		)

  ;; math-wrapper
  (:import-from :gl-editor.ast.math-wrapper
                :parse-math-wrapper
		)

  ;; nodes
  (:import-from :gl-editor.core.math-engine.nodes
                :math-ast-node
		)

  ;; parser
  (:import-from :gl-editor.core.math-engine.parser
		:parse-math-inline
		)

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

  ;; math-placement
  (:import-from :gl-editor.core.math-engine.math-placement
		:make-math-layout
		:math-layout-width
		:math-layout-ascent
		:math-layout-descent
		:math-layout-boxes
		:math-layout-caret-sites
		)

  ;; math-layout
  (:import-from :gl-editor.core.math-engine.math-layout
		:layout-math-node
		)

  ;; math-lines
  (:import-from :gl-editor.core.math-logic.math-lines
		:safe-math-layout
		:lookup-math-caret-site
		)

  ;; math-caret
  (:import-from :gl-editor.core.math-logic.math-caret
		:layout-offset->site
		:math-offset->pixel-x
		)

  ;; buffer-core
  (:import-from :gl-editor.core.buffer.buffer-core
                :buffer-line
                :buffer-line-count
		)

  ;; editor-state
  (:import-from :gl-editor.core.editor.editor-state
                :editor-wrap-mode
                :editor-max-buffer-width
                :editor-visual-layout-exclusive
                :editor-visual-layout-inclusive
                :editor-visual-layout-mode
                :editor-visual-lines
		:editor-cursor-x
		:editor-cursor-y
		)

  ;; display map
  (:import-from :gl-editor.core.state-dependents.display-map
		
		:+projection-identity+
		:display-map
		:make-display-map
		:display-map-entries
		
		:display-map-entry
		:make-display-map-entry
		
		:cursor-key
		:make-cursor-key
		:cursor-key-logical-pos
		:cursor-key-source-pos
		:cursor-key=
		:cursor-key<
		:cursor-key>
		
		:source->logical
		
		:make-identity-map-entry
		:dump-display-map-entry
		)
  
  (:export
   :fragment-delta
   :fragment-logical->source
   :fragement-source->logical

   :visual-y->v-row
   
   :measure-segment-width
   :visible-line-end
   
   ;; row contributions
   :row-contribution
   :make-row-contribution
   :row-contribution-fragment-index
   :row-contribution-top
   :row-contribution-ascent
   :row-contribution-baseline
   :row-contribution-descent
   :row-contribution-bottom
   :row-contribution-kind
   :row-contribution-payload
   
   ;; visual row
   :visual-row
   :make-visual-row
   :visual-row-top
   :visual-row-ascent
   :visual-row-baseline
   :visual-row-descent
   :visual-row-bottom
   :visual-row-height
   :visual-row-fragment-indices
   :visual-row-contributions
   
   ;; fragment struct + accessors
   :visual-fragment
   :make-visual-fragment
   :visual-fragment-type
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

   ;; layout struct + accessors
   :visual-layout
   :make-visual-layout
   :visual-layout-fragments
   :visual-layout-rows
   :visual-layout-line->rows
   :visual-layout-display-map
   :visual-layout-default-char-width
   :visual-layout-default-line-height

   ;; builder + mapping functions
   :finalize-row-geometry
   :build-visual-layout
   :logical->visual
   :visual->logical
   :pixel-x->logical
   :pixel-y->logical
   :sync-layouts
   :visual-layout-total-rows
   :logical-line->first-v-row
   :find-fragment-in-row
   :prev-fragment-in-row
   :next-fragment-in-row
   ))

(in-package :gl-editor.core.state-dependents.visual-lines)

;; helpers

(defun fragment-delta (frag)
  (multiple-value-list
   (values
   (- (visual-fragment-source-start frag)
      (visual-fragment-logical-start frag))
   
   (- (visual-fragment-source-end frag)
      (visual-fragment-logical-end frag)))))

(defun fragment-logical->source (frag logical-col)
  (+ (visual-fragment-source-start frag)
     (- logical-col
        (visual-fragment-logical-start frag))))

(defun fragment-source->logical (frag source-col)
  (+ (visual-fragment-logical-start frag)
     (- source-col
        (visual-fragment-source-start frag))))

(defun visual-y->v-row (layout y)
  (let ((rows (visual-layout-rows layout))
        (best-row nil))

    (maphash
     (lambda (v-row row)

       (let ((top    (visual-row-top row))
             (bottom (visual-row-bottom row)))

         (when (and (<= bottom y)
                    (>= top y))
           (setf best-row v-row))))

     rows)

    (or best-row 0)))

(defun measure-segment-width (segment char-width atlas)

  (typecase segment
    
    (text-segment
     (* (length (text-segment-text segment))
        char-width))

    (math-segment
     (let* ((source (math-segment-source segment))
            (ast    (math-segment-ast segment))
            (layout (safe-math-layout ast atlas)))

       (math-layout-width layout)))
    
    (t 0)))


(defun visible-line-end (editor line)
  (let* ((layout (editor-visual-lines editor))
         (last-end 0))
    (loop for frag across (visual-layout-fragments layout)
          do (when (= (visual-fragment-logical-line frag)
                      line)
               (setf last-end
                     (max last-end
                          (visual-fragment-logical-end frag)))))
    (format t "~&VISIBLE-LINE-END cursor-x=~A last-end=~A~%"
            (editor-cursor-x editor) last-end)
    last-end))

;;; ------------------------------------------------------------
;;; Visual model
;;; ------------------------------------------------------------

;; Fragment
;;     ↓ contributes
;; RowContribution
;;     ↓ aggregated into
;; VisualRow
;;     ↓ laid out by
;; VisualLayout
;;     ↓ consumed by
;; Renderer

;; visual-lines.lisp
;;
;;     fragments
;;         ↓
;;     fragment metrics
;;         ↓
;;     row metrics
;;         ↓
;;     visual-row geometry
;;
;; layout.lisp
;; 
;;     visual-row geometry
;;         ↓
;;     render nodes


(defstruct visual-fragment
  type
  
  ;; row membership
  v-row

  ;; navigation
  v-col-start
  v-col-end

  ;; logical/projected
  logical-line
  logical-start
  logical-end

  ;; source/raw-buffer
  source-line
  source-start
  source-end
  
  ;; projection metadata
  projection-kind
  
  ;; geometry
  ;; geometry relative to owning row
  pos
  width
  
  ;; fragment has vertical semantics not just horizontal semantics
  ;; requirements supplied by segment
  frags-above
  frags-below
  baseline-offset

  ;; component/payload
  segment
  ;; intra segment boundaries
  intra-segment-entry
  intra-segment-exit)

(defstruct row-contribution

  fragment-index

  top
  ascent
  baseline
  descent
  bottom

  kind
  payload)

;; visual-row is the ONLY owner of vertical geometry.
;;
;; Every consumer must derive its Y coordinates from:
;;
;;   top
;;   baseline
;;   bottom
;;   height
;;
;; Never directly use:
;;
;;   v-row
;;   line-height
;;
;; except when constructing the row model itself.

(defstruct visual-row
  ;; Row geometry is baseline-centric.
  ;;
  ;; baseline  = canonical row baseline.
  ;;
  ;; ascent    = distance from baseline toward top.
  ;; descent   = distance from baseline toward bottom.
  ;;
  ;; top       = baseline + ascent.
  ;; bottom    = baseline - descent.
  ;;
  ;; These are logical row coordinates and are intentionally
  ;; independent of the renderer's coordinate orientation.
  ;; invariants:
  ;;
  ;; top
  ;; bottom
  ;; height
  ;; height

  top
  ascent
  baseline
  descent
  bottom
  height

  fragment-indices

  contributions)

(defstruct visual-layout
  ;; vector of visual-fragment
  fragments

  ;; hash-table: v-row -> visual-row
  rows

  ;; logical-line -> vector of v-row indices
  line->rows

  display-map
  
  default-char-width
  default-line-height
  )

;;; ------------------------------------------------------------
;;; Build visual layout from buffer
;;; ------------------------------------------------------------

(defun finalize-row-geometry (layout atlas)
  
  ;; ------------------------------------------------------------
  ;; 1. Build the visual fragment layout
  ;; ------------------------------------------------------------

  (let* ((frags (visual-layout-fragments layout))
	 (rows  (visual-layout-rows layout)))
    
    ;; ============================================================
    ;; 2. First pass
    ;;
    ;; Measure every fragment.
    ;;
    ;; Text:
    ;;   ascent  = font ascent
    ;;   descent = positive distance below baseline
    ;;
    ;; Math:
    ;;   use math-layout's ascent/descent directly.
    ;; ============================================================

    ;; measure fragments
    (loop for frag across frags do
	  
	  (let* ((segment
		  (visual-fragment-segment frag)))
	    
            (when segment
	      
              (typecase segment
		
		;; ----------------------------------------------------
		;; Math fragment
		;; ----------------------------------------------------
		
		(math-segment
		 (let* ((ast
			 (math-segment-ast segment))
			
			;; Layout the math exactly once for measurement.
			;;
			;; The layout is centered around a baseline of zero.
			;; Its ascent/descent are used to determine the vertical
			;; requirements of this visual fragment.
			(metrics
			 (safe-math-layout ast atlas))
			
			(frag-above
			 (math-layout-ascent metrics))
			
			(frag-below
			 (math-layout-descent metrics)))
		   
		   (setf
		    (visual-fragment-frags-above frag)
		    frag-above
		    
		    (visual-fragment-frags-below frag)
		    frag-below
		    
		    ;; Math is measured around its own baseline.
		    (visual-fragment-baseline-offset frag)
		    0)))
		
		;; ----------------------------------------------------
		;; Text fragment
		;; ----------------------------------------------------
		
		(text-segment
		 (let* ((ascent
			 (glyph-atlas-ascent atlas))
			
			;; stb gives descent as a negative value.
			;; Our layout representation uses a positive
			;; distance below the baseline.
			(descent
			 (- (glyph-atlas-descent atlas))))
		   
		   (setf
                    (visual-fragment-frags-above frag)
                    ascent
		    
                    (visual-fragment-frags-below frag)
                    descent
		    
                    (visual-fragment-baseline-offset frag)
                    0)))

		;; boundary

		(boundary
		 (setf
		  (visual-fragment-frags-above frag) 0
		  (visual-fragment-frags-below frag) 0
		  (visual-fragment-baseline-offset frag) 0))
		
		(segment-boundary
		 (setf
		  (visual-fragment-frags-above frag) 0
		  (visual-fragment-frags-below frag) 0
		  (visual-fragment-baseline-offset frag) 0))

		(intra-segment-boundary
		 (setf
		  (visual-fragment-frags-above frag) 0
		  (visual-fragment-frags-below frag) 0
		  (visual-fragment-baseline-offset frag) 0))
		
		))))
    
    ;; ============================================================
    ;; 3. Second pass
    ;;
    ;; Calculate the actual baseline/top/height of every visual row.
    ;; ============================================================

    ;; compute row metrics
    (maphash
     (lambda (v-row row)
       
       (let ((max-above 0)
             (max-below 0)
             (max-baseline-offset 0))
	 
         ;; Examine every fragment belonging to this row.
         (loop for frag-index across (visual-row-fragment-indices row) do
	       
	       (let* ((frag
		       (aref
			(visual-layout-fragments layout)
			frag-index))
		      
		      (above
		       (visual-fragment-frags-above frag))
		      
		      (below
		       (visual-fragment-frags-below frag))
		      
		      (baseline-offset
		       (visual-fragment-baseline-offset frag)))
		 
		 ;; Space above the row baseline.
		 (setf max-above
		       (max
			max-above
			(+ above baseline-offset)))
		 
		 ;; Space below the row baseline.
		 (setf max-below
		       (max
			max-below
			(- below baseline-offset)))
		 
		 (setf max-baseline-offset
		       (max
			max-baseline-offset
			baseline-offset))))
	 
	 
         ;; Canonical baseline for the row.
         ;;
         ;; This remains anchored to the normal text baseline.
         (let ((row-height
		(+ max-above
		   max-below)))

	   (setf (visual-row-ascent row)
		 max-above
		 
		 (visual-row-descent row)
		 max-below
		 
		 (visual-row-height row)
		 row-height))))
     
     rows)

    (let ((previous-row nil))
      
      (loop for row-number from 0
            below (visual-layout-total-rows layout)
	    
            for row = (gethash row-number rows)
	    
            when row do
	    
            (if previous-row
		
		;; place relative to previous row
		(setf (visual-row-baseline row)
		      
                      (+ (visual-row-baseline previous-row)
			 (visual-row-descent previous-row)
			 *row-gap*
			 (visual-row-ascent row)))
		
		;; first row
		(setf (visual-row-baseline row)
                      (visual-row-ascent row)))
	    
            (setf (visual-row-top row)
                  (+ (visual-row-baseline row)
                     (visual-row-ascent row)))
	    
            (setf (visual-row-bottom row)
                  (- (visual-row-baseline row)
                     (visual-row-descent row)))
	    
            (setf previous-row row)))
    
    layout))


(defun build-visual-layout (buffer char-width line-height viewport-width editor atlas
			    &optional layout)

  ;;(format t "~&===== BUILD VISUAL LAYOUT =====~%")

  (let ((exclusive (build-exclusive-layout buffer char-width line-height viewport-width editor atlas))
        (inclusive (build-inclusive-layout buffer char-width line-height viewport-width editor atlas)))
    ;; store both layouts
    (setf (editor-visual-layout-exclusive editor) exclusive
          (editor-visual-layout-inclusive editor) inclusive)

    ;; determine which layout should be active
    (let ((active (case (or layout (editor-visual-layout-mode editor))
                    (:exclusive exclusive)
                    (:inclusive inclusive))))

      (finalize-row-geometry active atlas)
      
      ;; sync editor's active layout
      (setf (editor-visual-lines editor) active)
      ;; return active layout
      active)))

(defun build-exclusive-layout (buffer char-width line-height viewport-width editor atlas)
  "Build visual layout for BUFFER given CHAR-WIDTH, LINE-HEIGHT, and VIEWPORT-WIDTH.
EDITOR controls wrap mode; layout always covers the entire buffer."
  (let ((cols-per-line
         (if (editor-wrap-mode editor)
             (max 0 (floor viewport-width char-width))
             #|most-positive-fixnum|#
             ;; no wrap: use actual buffer width
             (max 0 (editor-max-buffer-width editor))))	
        (fragments (make-array 0 :adjustable t :fill-pointer 0))
        (rows (make-hash-table))
        (line->rows (make-hash-table))
	(v-row 0)
	(display-map-entries
	 (make-array 0
		     :adjustable t
		     :fill-pointer 0)))

    (dotimes (logical-y (buffer-line-count buffer))
      (let* ((raw-line  (buffer-line buffer logical-y))
	     (doc-line  (string->document-line raw-line))
             (len       (length raw-line))
	     (segments  (document-line-segments doc-line))
	     (v-col       0)
	     (pixel-x     0)
	     (source-col  0)
	     (logical-col 0))

	(format t "~&RAW-LINE=~S~%" raw-line)
	(format t "~&SEGMENT COUNT=~A~%"
		(length segments))

	(dolist (seg segments)
	  (format t "~&SEG=~S~%" seg))
	
	;; segments
	(dolist (segment segments)
	  (when segment
	    
	    (format t "~&BUILD FRAGMENT TYPE=~S~%"
		    (type-of segment))
	    
	    (let* ((source-len
		    (typecase segment
		      
		      (text-segment
		       (length
			(text-segment-text segment)))
		      
		      (math-segment
		       (length
			(math-segment-source segment)))

		      (boundary
		       0)

		      (segment-boundary
		       0)

		      (intra-segment-boundary
		       0)
		      
		      ))
		   
		   (logical-len
		    (typecase segment
		      
		      (text-segment
		       (length
			(text-segment-text segment)))
		      
		      (math-segment
		       (length
			(math-segment-ast segment)))

		      (boundary
		       0)

		      (segment-boundary
		       0)

		      (intra-segment-boundary
		       0)

		      ))
		   
		   (display-len
		    logical-len)
		   
		   (segment-width
		    (measure-segment-width
		     segment
		     char-width
		     atlas))
		   
		   (frag (make-visual-fragment
			  :type (or
				 (segment-type segment)
				 (segment-boundary-type segment))
			  
                          ;; visual
                          :v-row v-row
			  :v-col-start v-col
			  :v-col-end (+ v-col logical-len)
			  
			  ;; logical/projected
                          :logical-line logical-y
			  :logical-start logical-col
			  :logical-end (+ logical-col logical-len)

			  ;; source/raw
			  :source-line logical-y
			  :source-start source-col
			  :source-end (+ source-col source-len)

			  ;; metadata
			  :projection-kind
			  (if (= source-len logical-len)
			      :identity
			      :collapsed)
			  
			  ;; geometry
			  :pos pixel-x
			  :width segment-width

			  ;; component/payload
			  :segment segment

			  #|
			  :intra-segment-entry
			  (when (typep segment 'math-segment)
			    (math-segment-entry-boundary segment))
			  
			  :intra-segment-exit
			  (when (typep segment 'math-segment)
			    (math-segment-exit-boundary segment))
			  |#
			  )))

	      #|
	      (when (typep (visual-fragment-segment frag) 'math-segment)
		(setf (math-segment-entry-boundary segment)
		      (make-cursor-key
		       :logical-pos logical-col
		       :source-pos (+ logical-col logical-len))
		      
		      (math-segment-exit-boundary segment)
		      (make-cursor-key
		       :logical-pos (+ logical-col logical-len)
		       :source-pos  (+ source-col source-len))))
	      |#
	      (format t
		      "~&FRAG ~S SEG ~S logical=~A..~A pos=~A width=~A~%"
		      (visual-fragment-type frag)
		      (type-of (visual-fragment-segment frag))
		      (visual-fragment-logical-start frag)
		      (visual-fragment-logical-end frag)
		      (visual-fragment-pos frag)
		      (visual-fragment-width frag))
	      
	      ;; push fragment
	      (vector-push-extend frag fragments)

	      (let ((map-entry
		     (make-display-map-entry
		      
		      :source-start source-col
		      :source-end (+ source-col source-len)
		      
		      :logical-start logical-col
		      :logical-end (+ logical-col logical-len)
		      
		      :display-start v-col
		      :display-end (+ v-col display-len)
		      
		      :segment segment
		      
		      :kind (type-of segment)
		      
		      :projection-kind
		      (if (= source-len logical-len)
			  :identity
			  :collapsed))))
		
		(vector-push-extend
		 map-entry
		 display-map-entries)

		;;(dump-display-map-entry map-entry)
		)
	      #|
	      (format t "~&VISUAL MATH/SEGMENT: ~S
                                                   pos=~A
                                                 width=~A
                                                 v-col=[~A..~A]
                                               logical=[~A..~A]
                                                source=[~A..~A]
                                                 delta=~A~%"
		      (type-of segment)
		      (visual-fragment-pos frag)
		      (visual-fragment-width frag)
		      (visual-fragment-v-col-start frag)
		      (visual-fragment-v-col-end frag)
		      (visual-fragment-logical-start frag)
		      (visual-fragment-logical-end frag)
		      (visual-fragment-source-start frag)
		      (visual-fragment-source-end frag)
		      (values
			  (fragment-delta frag)))
	      |#
	      ;; Register it in the current row.
	      ;; hash-table: v-row -> visual-row

	      (let ((row (gethash v-row rows)))
		(unless row
		  (setf row
			(make-visual-row
			 :fragment-indices
			 (make-array 0
				     :adjustable t
				     :fill-pointer 0))
			(gethash v-row rows)
			row))
		
		(vector-push-extend
		 (1- (length fragments))
		 (visual-row-fragment-indices row)))

	      ;; Register the row for this logical line.
	      ;; hash-table: v-row -> visual-row

	      (let ((vec (gethash logical-y line->rows)))
		(unless (and vec
			     (> (length vec) 0)
			     (= (aref vec (1- (length vec)))
				v-row))
		  (unless vec
		    (setf vec (make-array 0 :adjustable t :fill-pointer 0)
			  (gethash logical-y line->rows) vec))
		  (vector-push-extend v-row vec)))


	      ;; NOW advance to the next fragment.
	      (incf source-col source-len)
	      (incf logical-col logical-len)
	      (incf v-col logical-len)
	      (incf pixel-x segment-width))))
	
	(incf v-row)))
    
    (make-visual-layout
     :fragments fragments
     :rows rows
     :line->rows line->rows
     :display-map (make-display-map :entries display-map-entries)
     :default-char-width char-width
     :default-line-height line-height)))

(defun build-inclusive-layout (buffer char-width line-height viewport-width editor atlas)
  "Build visual layout for BUFFER given CHAR-WIDTH, LINE-HEIGHT, and VIEWPORT-WIDTH.
EDITOR controls wrap mode; layout always covers the entire buffer."
  (let ((cols-per-line
         (if (editor-wrap-mode editor)
             (max 1 (floor viewport-width char-width))
             #|most-positive-fixnum|#
             ;; no wrap: use actual buffer width
             (max 1 (editor-max-buffer-width editor))))
        (fragments (make-array 0 :adjustable t :fill-pointer 0))
        (rows (make-hash-table))
        (line->rows (make-hash-table))
	(v-row 0)
	(display-map-entries
	 (make-array 0
		     :adjustable t
		     :fill-pointer 0)))
    
    (dotimes (logical-y (buffer-line-count buffer))
      (let* ((raw-line  (buffer-line buffer logical-y))
	     (doc-line  (string->document-line raw-line))
             (len       (length raw-line))
	     (segments  (document-line-segments doc-line))
	     (v-col       0)
	     (pixel-x     0)
	     (source-col  0)
	     (logical-col 0))

	;; segments
	(dolist (segment segments)
	  (when segment
	    (typecase segment
	      (math-segment
	       (progn
		 (format t "~&====================~%")
		 (format t "~&SOURCE = ~S~%"
			 (math-segment-source segment))
		 (format t "~&LEN(SOURCE) = ~A~&"
			 (length (math-segment-source segment)))
		 (format t "~&AST = ~S~%"
			 (math-segment-ast segment))
		 (format t "~&LEN(AST) = ~A~%"
			 (length (math-segment-ast segment))))))
	    
	    (let* ((source-len
		    (typecase segment
		      
		      (text-segment
		       (length
			(text-segment-text segment)))
		      
		      (math-segment
		       (length
			(math-segment-source segment)))

		      (boundary
		       0)

		      (segment-boundary
		       0)

		      (intra-segment-boundary
		       0)
		      
		      ))
		   
		   (logical-len
		    (typecase segment
		      
		      (text-segment
		       (length
			(text-segment-text segment)))
		      
		      (math-segment
		       (length
			(math-segment-ast segment)))

		      (boundary
		       0)

		      (segment-boundary
		       0)

		      (intra-segment-boundary
		       0)

		      ))
		   
		   (display-len
		    logical-len)

		   (segment-width
		    (measure-segment-width
		     segment
		     char-width
		     atlas))
		   
		   (frag (make-visual-fragment
			  :type (or
				 (segment-type segment)
				 (segment-boundary-type segment))
			  
			  ;; visual
                          :v-row v-row
			  :v-col-start v-col
			  :v-col-end (+ v-col logical-len)
			  
			  ;; logical/projected
                          :logical-line logical-y
			  :logical-start logical-col
			  :logical-end (+ logical-col logical-len)

			  ;; source/raw
			  :source-line logical-y
			  :source-start source-col
			  :source-end (+ source-col source-len)

			  ;; metadata
			  :projection-kind
			  (if (= source-len logical-len)
			      :identity
			      :collapsed)

			  ;; geometry.
			  :pos pixel-x
			  :width segment-width

			  ;; component
			  :segment segment

			  #|
			  :intra-segment-entry
			  (when (typep segment 'math-segment)
			    (math-segment-entry-boundary segment))
			  
			  :intra-segment-exit
			  (when (typep segment 'math-segment)
			    (math-segment-exit-boundary segment))
			  |#
                          )))

	      #|
	      (when (typep (visual-fragment-segment frag) 'math-segment)
		(setf (math-segment-entry-boundary segment)
		      (make-cursor-key
		       :logical-pos logical-col
		       :source-pos (+ logical-col logical-len))
		      
		      (math-segment-exit-boundary segment)
		      (make-cursor-key
		       :logical-pos (+ logical-col logical-len)
		       :source-pos  (+ source-col source-len))))
	      |#
	      (format t
		      "~&FRAG ~S source=[~A,~A] logical=[~A,~A] segment=~S pos=~A width=~A~%"
		      (visual-fragment-type frag)
		      (visual-fragment-source-start frag)
		      (visual-fragment-source-end frag)
		      (visual-fragment-logical-start frag)
		      (visual-fragment-logical-end frag)
		      (type-of (visual-fragment-segment frag))
		      (visual-fragment-pos frag)
		      (visual-fragment-width frag))

	      ;; Store the fragment at the CURRENT position
	      ;; push fragment
	      (vector-push-extend frag fragments)


	      (let ((map-entry
		     (make-display-map-entry
		      
		      :source-start source-col
		      :source-end (+ source-col source-len)
		      
		      :logical-start logical-col
		      :logical-end (+ logical-col logical-len)
		      
		      :display-start v-col
		      :display-end (+ v-col display-len)
		      
		      :segment segment
		      
		      :kind (type-of segment)
		      
		      :projection-kind
		      (if (= source-len logical-len)
			  :identity
			  :collapsed))))
		
		(vector-push-extend
		 map-entry
		 display-map-entries)

		;;(dump-display-map-entry map-entry)
		)

	      #|
	      (format t "~&VISUAL MATH/SEGMENT: ~S
                                                   pos=~A
                                                 width=~A
                                                 v-col=[~A..~A]
                                               logical=[~A..~A]
                                                source=[~A..~A]
                                                 delta=~A~%"
		      (type-of segment)
		      (visual-fragment-pos frag)
		      (visual-fragment-width frag)
		      (visual-fragment-v-col-start frag)
		      (visual-fragment-v-col-end frag)
		      (visual-fragment-logical-start frag)
		      (visual-fragment-logical-end frag)
		      (visual-fragment-source-start frag)
		      (visual-fragment-source-end frag)
		      (values
			  (fragment-delta frag)))
	      |#
	      ;; Register it in the current row.
	      ;; hash-table: v-row -> visual-row		  

	      (let ((row (gethash v-row rows)))
		(unless row
		  (setf row
			(make-visual-row
			 :fragment-indices
			 (make-array 0
				     :adjustable t
				     :fill-pointer 0))
			(gethash v-row rows)
			row))
		
		(vector-push-extend
		 (1- (length fragments))
		 (visual-row-fragment-indices row)))


	      ;; Register the row for this logical line.
	      ;; hash-table: v-row -> visual-row
	      (let ((vec (gethash logical-y line->rows)))
		(unless (and vec
			     (> (length vec) 0)
			     (= (aref vec (1- (length vec)))
				v-row))
		  (unless vec
		    (setf vec (make-array 0 :adjustable t :fill-pointer 0)
			  (gethash logical-y line->rows) vec))
		  (vector-push-extend v-row vec)))
	      
	      ;; Now advance to the next segment
	      (incf source-col source-len)
	      (incf logical-col logical-len)
	      (incf v-col logical-len)
	      (incf pixel-x segment-width))))
	
	(incf v-row)))

    (make-visual-layout
     :fragments fragments
     :rows rows
     :line->rows line->rows
     :display-map (make-display-map :entries display-map-entries)
     :default-char-width char-width
     :default-line-height line-height)))

;;; ------------------------------------------------------------
;;; Mapping: logical → visual
;;; ------------------------------------------------------------

(defun logical->visual (editor logical-line logical-col &optional layout)
  (let ((mode (or layout (editor-visual-layout-mode editor))))
    (case mode
      (:exclusive (logical->visual-exclusive editor logical-line logical-col))
      (:inclusive (logical->visual-inclusive editor logical-line logical-col)))))

(defun logical->visual-exclusive (editor logical-line logical-col)
  (let* ((layout (editor-visual-layout-exclusive editor))
         (frags  (coerce (visual-layout-fragments layout) 'list))
         (line-frags (remove-if-not
                      (lambda (f)
                        (= (visual-fragment-logical-line f) logical-line))
                      frags)))
    (when (null line-frags)
      (return-from logical->visual-exclusive (values logical-col 0)))

    ;; find fragment containing logical-col
    (dolist (frag line-frags)
      (let ((vs (visual-fragment-logical-start frag))
            (ve (visual-fragment-logical-end   frag)))

	#|
	(format t
	"~&CHECK-EXCLUSIVE logical=~A vs=~A ve=~A~%"
	logical-col
	vs
	ve)
	|#
        (when (and (>= logical-col vs)
		   (< logical-col ve))
          (let ((v-row (visual-fragment-v-row frag))
                (v-col (+ (visual-fragment-v-col-start frag)
                          (- logical-col vs))))
            (return-from logical->visual-exclusive (values v-col v-row))))))

    ;; clamp to end of last fragment
    (let* ((last (car (last line-frags)))
           (v-row (visual-fragment-v-row last))
           (v-col (visual-fragment-v-col-end last))
	   (end (visible-line-end editor
				  (editor-cursor-y editor))))

      (format t
	      "~&LOGICAL->VISUAL-EXCLUSIVE FALLTHROUGH: logical=~A v-col=~A end=~A~%"
	      logical-col
	      v-col
	      end)
      
      (values v-col v-row)
      ;;(values end v-row)
      )))

(defun logical->visual-inclusive (editor logical-line logical-col)
  (let* ((layout (editor-visual-layout-inclusive editor))
         (frags  (coerce (visual-layout-fragments layout) 'list))
         (line-frags (remove-if-not
                      (lambda (f)
                        (= (visual-fragment-logical-line f) logical-line))
                      frags)))
    #|
    (format t
    "~&CHECK-INCLUSIVE-BF logical-col=~A logical-line=~A~%"
    logical-col
    logical-line)
    |#
    
    (when (null line-frags)
      (return-from logical->visual-inclusive (values logical-col 0)))

    ;; find fragment containing logical-col
    (dolist (frag line-frags)
      (let ((vs (visual-fragment-logical-start frag))
            (ve (visual-fragment-logical-end   frag)))

	#|
	(format t
	"~&CHECK-INCLUSIVE logical=~A vs=~A ve=~A~%"
	logical-col
	vs
	ve)
	|#
	
	(when (and (>= logical-col vs)
		   (<= logical-col ve))
          (let ((v-row (visual-fragment-v-row frag))
                (v-col (+ (visual-fragment-v-col-start frag)
                          (- logical-col vs))))
	    #|
	    (format t "~&CHECK-INCLUSIVE-AF v-row=~A v-col=~A~&"
	    v-row v-col)
	    |#
	    (return-from logical->visual-inclusive (values v-col v-row))))))

    ;; clamp to end of last fragment
    (let* ((last (car (last line-frags)))
           (v-row (visual-fragment-v-row last))
           (v-col (visual-fragment-v-col-end last))
	   (end (visible-line-end editor
				  (editor-cursor-y editor))))
      
      (format t
	      "~&LOGICAL->VISUAL-INCLUSIVE FALLTHROUGH: logical=~A v-col=~A end=~A~%"
	      logical-col
	      v-col
	      end)

      (values v-col v-row)
      ;;(values end v-row)
      )))

;;; ------------------------------------------------------------
;;; Mapping: visual → logical
;;; ------------------------------------------------------------

(defun visual->logical (editor v-row v-col &optional layout)
  (let ((mode (or layout (editor-visual-layout-mode editor))))
    (case mode
      (:exclusive (visual->logical-exclusive editor v-row v-col))
      (:inclusive (visual->logical-inclusive editor v-row v-col)))))

(defun visual->logical-exclusive (editor v-row v-col)
  "Map visual (v-row, v-col) to logical (col, line) in EDITOR."
  (let* ((layout (editor-visual-layout-exclusive editor))
         (frags  (visual-layout-fragments layout)))

    ;; collect fragments for this v-row
    (let ((row-frags (make-array 0 :adjustable t :fill-pointer 0)))
      (loop for frag across frags do
            (when (= (visual-fragment-v-row frag) v-row)
              (vector-push-extend frag row-frags)))

      (when (= (length row-frags) 0)
        (return-from visual->logical-exclusive (values 0 0)))

      ;; find fragment containing v-col
      (loop for frag across row-frags do
            (let ((vs (visual-fragment-v-col-start frag))
                  (ve (visual-fragment-v-col-end   frag)))
              (when (and (>= v-col vs)
			 (< v-col ve))
                (let* ((logical-line  (visual-fragment-logical-line frag))
                       (logical-start (visual-fragment-logical-start frag))
                       (logical-col   (+ logical-start (- v-col vs))))
                  (return-from visual->logical-exclusive
                    (values logical-col logical-line))))))

      ;; clamp to end of last fragment
      (let* ((last (aref row-frags (1- (length row-frags))))
             (logical-line  (visual-fragment-logical-line last))
             (logical-col   (visual-fragment-logical-end last))
	     (end (visible-line-end editor
				    (editor-cursor-y editor))))

        (values logical-col logical-line)
	;;(values end logical-line)
	))))

(defun visual->logical-inclusive (editor v-row v-col)
  "Map visual (v-row, v-col) to logical (col, line) in EDITOR."
  (let* ((layout (editor-visual-layout-inclusive editor))
         (frags  (visual-layout-fragments layout)))

    ;; collect fragments for this v-row
    (let ((row-frags (make-array 0 :adjustable t :fill-pointer 0)))
      (loop for frag across frags do
            (when (= (visual-fragment-v-row frag) v-row)
              (vector-push-extend frag row-frags)))

      (when (= (length row-frags) 0)
        (return-from visual->logical-inclusive (values 0 0)))

      ;; find fragment containing v-col
      (loop for frag across row-frags do
            (let ((vs (visual-fragment-v-col-start frag))
                  (ve (visual-fragment-v-col-end   frag)))
              (when (and (>= v-col vs)
			 (<= v-col ve))
                (let* ((logical-line  (visual-fragment-logical-line frag))
                       (logical-start (visual-fragment-logical-start frag))
                       (logical-col   (+ logical-start (- v-col vs))))
                  (return-from visual->logical-inclusive
                    (values logical-col logical-line))))))

      ;; clamp to end of last fragment
      (let* ((last (aref row-frags (1- (length row-frags))))
             (logical-line  (visual-fragment-logical-line last))
             (logical-col   (visual-fragment-logical-end last))
	     (end (visible-line-end editor
				    (editor-cursor-y editor))))
	
        (values logical-col logical-line)
	;;(values end logical-line)
	))))

;;; ------------------------------------------------------------
;;; pixel position helper
;;; ------------------------------------------------------------

(defun pixel-x->logical (editor v-row pixel-x)
  (let* ((layout (editor-visual-lines editor))
         (row    (gethash v-row (visual-layout-rows layout))))
    (when row
      (loop for frag-index across
            (visual-row-fragment-indices row)
            for frag =
            (aref (visual-layout-fragments layout)
                  frag-index)

            for start-x = (visual-fragment-pos frag)
            for end-x =
            (+ start-x
               (visual-fragment-width frag))

            when (and (>= pixel-x start-x)
                      (<= pixel-x end-x))

            do
            (let ((segment
                   (visual-fragment-segment frag)))

              (typecase segment

                (text-segment
                 (let* ((relative-x
                         (- pixel-x start-x))
                        (char-width
                         (visual-layout-default-char-width
                          layout))
                        (offset
                         (round
                          (/ relative-x char-width))))
                   (return-from pixel-x->logical
                     (values
                      (+ (visual-fragment-logical-start frag)
                         offset)
                      (visual-fragment-logical-line frag)))))

                (math-segment
                 ;; Math needs its actual caret sites.
                 ;; This is the part we will fill in next.

		 (let* ((segment (visual-fragment-segment frag))
			(source  (math-segment-source segment))
			(ast     (math-segment-ast segment))
			(layout  (safe-math-layout ast *atlas*))
			(sites   (math-layout-caret-sites layout))
			(local-x (- pixel-x
				    (visual-fragment-pos frag)))
			(site
			 (when sites
			   (reduce
			    (lambda (a b)
			      (if (< (abs (- (math-caret-site-pixel-x a)
					     local-x))
				     (abs (- (math-caret-site-pixel-x b)
					     local-x)))
				  a
				  b))
			    sites))))
		   (when site (format t "~&SITE: ~A~&" site))
		   (if site
		       (let* ((ast-offset
			       (math-caret-site-offset site))
			      (buffer-offset
			       (+ (length "@math{")
			       ast-offset)))
			 (return-from pixel-x->logical
			   (values
			    (+ (visual-fragment-logical-start frag)
			       buffer-offset)
			    (visual-fragment-logical-line frag))))
		       (values
			(visual-fragment-logical-start frag)
			(visual-fragment-logical-line frag))))))))

      ;; No fragment contains X: clamp to the last fragment.
      (let* ((frags (visual-layout-fragments layout))
             (row-frags (visual-row-fragment-indices row)))
        (when (> (length row-frags) 0)
          (let* ((last-index
                  (aref row-frags
                        (1- (length row-frags))))
                 (last
                  (aref frags last-index))
		 (end (visible-line-end editor
					(editor-cursor-y editor))))
            (values
             (visual-fragment-logical-end last)
	     ;;end
             (visual-fragment-logical-line last))))))))

(defun pixel-y->logical (editor v-row pixel-y pixel-x)
  (let* ((layout (editor-visual-lines editor))
         (row    (gethash v-row
                          (visual-layout-rows layout))))
    (when row
      (loop for frag-index across
            (visual-row-fragment-indices row)
            for frag =
            (aref (visual-layout-fragments layout)
                  frag-index)
            do
            (let ((segment
                   (visual-fragment-segment frag)))
              (typecase segment
                (text-segment
                 ;; Text has no internal vertical caret positions.
                 ;; Keep the current X mapping.
                 (multiple-value-bind (lx ly)
                     (pixel-x->logical
                      editor
                      v-row
                      pixel-x)
                   (return-from pixel-y->logical
                     (values lx ly))))

                (math-segment
                 (let* ((source (math-segment-source segment))
			(ast    (math-segment-ast segment))
                        (math-layout (safe-math-layout ast *atlas*))
                        (sites
                         (math-layout-caret-sites math-layout))
                        (local-x
                         (- pixel-x
                            (visual-fragment-pos frag)))
                        (site
                         (when sites
                           (reduce
                            (lambda (a b)
                              (let ((da
                                     (+ (abs
                                         (- (math-caret-site-pixel-x a)
                                            local-x))
                                        (abs
                                         (- (math-caret-site-pixel-y a)
                                            pixel-y))))
                                    (db
                                     (+ (abs
                                         (- (math-caret-site-pixel-x b)
                                            local-x))
                                        (abs
                                         (- (math-caret-site-pixel-y b)
                                            pixel-y)))))
                                (if (< da db) a b)))
                            sites))))
                   (when site
                     (let* ((ast-offset
                             (math-caret-site-offset site))
                            (buffer-offset
                             (+ (length "@math{")
                             ast-offset)))
                       (return-from pixel-y->logical
                         (values
                          (+ (visual-fragment-logical-start frag)
                             buffer-offset)
                          (visual-fragment-logical-line frag))))))))))
      nil)))

;;; ------------------------------------------------------------
;;; Layout syncing helper
;;; ------------------------------------------------------------

(defun sync-layouts (editor &optional layout)
  (let ((exclusive (editor-visual-layout-exclusive editor))
        (inclusive (editor-visual-layout-inclusive editor)))

    ;; determine which layout should be active
    (let ((active (case (or layout (editor-visual-layout-mode editor))
                    (:exclusive exclusive)
                    (:inclusive inclusive))))

      ;; sync editor's active layout
      (setf (editor-visual-lines editor) active))))

;;; ------------------------------------------------------------
;;; Layout queries
;;; ------------------------------------------------------------

(defun visual-layout-total-rows (layout)
  (let ((max-row -1))
    (maphash (lambda (k v)
               (declare (ignore v))
               (setf max-row (max max-row k)))
             (visual-layout-rows layout))
    (1+ max-row)))

(defun logical-line->first-v-row (layout logical-line)
  "Return the first visual row index for LOGICAL-LINE."
  (let ((vec (gethash logical-line (visual-layout-line->rows layout))))
    (if (and vec (> (length vec) 0))
        (aref vec 0)
        0)))  ;; fallback: top

(defun find-fragment-in-row (layout vy vx)
  (let* ((row (gethash vy (visual-layout-rows layout)))
         (row-frags (visual-row-fragment-indices row)))

    (loop for frag-index across row-frags
          for frag = (aref (visual-layout-fragments layout)
                           frag-index)
          when (and (>= vx (visual-fragment-v-col-start frag))
                    (<= vx (visual-fragment-v-col-end frag)))
          return frag)))

(defun prev-fragment-in-row (layout vy frag)
  (let* ((row
          (gethash vy (visual-layout-rows layout)))

         (row-frags
          (visual-row-fragment-indices row))

	 (frag-index
	  (position frag
		    (visual-layout-fragments layout)
		    :test #'eq))

         (idx
          (position frag-index row-frags)))

    (when (and idx
	       (> idx 0)
	       (position frag-index row-frags :test #'=))
      (aref (visual-layout-fragments layout)
            (aref row-frags (1- idx))))))

(defun next-fragment-in-row (layout vy frag)
  (let* ((row
          (gethash vy (visual-layout-rows layout)))

         (row-frags
          (visual-row-fragment-indices row))

	 (frag-index
	  (position frag
		    (visual-layout-fragments layout)
		    :test #'eq))

         (idx
          (position frag-index row-frags)))
    
    (when (and idx
	       (position frag-index row-frags :test #'=)
               (< idx (1- (length row-frags))))
      (aref (visual-layout-fragments layout)
            (aref row-frags (1+ idx))))))
