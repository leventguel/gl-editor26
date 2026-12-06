(defpackage :gl-editor.core.state-dependents.layout
  (:use :cl
        :gl-editor.core.config
        :gl-editor.core.buffer.buffer-core
        :gl-editor.core.nodes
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

  ;; glyph-atlas
  (:import-from :gl-editor.fonts.glyph-atlas
                :atlas
                :glyph-atlas-ascent
                :glyph-atlas-descent
                :glyph-atlas-char-width
		:glyph-atlas-line-height
		)

  ;; math-lines
  (:import-from :gl-editor.core.math-logic.math-lines
		:safe-math-layout
		:lookup-math-caret-site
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

  ;; math nodes
  (:import-from :gl-editor.core.math-engine.nodes
                :math-ast-node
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
  
  ;; math layout
  (:import-from :gl-editor.core.math-engine.math-placement
                :math-layout-width
                :math-layout-ascent
                :math-layout-descent
                :math-layout-boxes
		:math-layout-caret-sites
                :math-box-x
                :math-box-y
                :math-box-char
                :math-box-width
                :math-box-height
                :math-box-baseline
                :math-box-kind
                :translate-boxes
		)

  ;; math-layout
  (:import-from :gl-editor.core.math-engine.math-layout
                :make-math-layout
                :layout-math-node
		)

  ;; math parser
  (:import-from :gl-editor.core.math-engine.parser
                :parse-math-inline
		)

  ;; editor-state
  (:import-from :gl-editor.core.editor.editor-state
                :editor-cursor-node
                :editor-cursor-x
                :editor-cursor-y
		:editor-cursor-boundary
		:editor-cursor-boundary-affinity
                :editor-visual-lines
                :editor-scroll-x
                :editor-scroll-y
                :editor-max-buffer-width
                :recompute-max-buffer-width
		)

  ;; visual-lines
  (:import-from :gl-editor.core.state-dependents.visual-lines

		:fragment-delta
		:fragment-logical->source
		:fragment-source->logical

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
		:visual-fragment-source-start
		:visual-fragment-source-end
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

                :logical->visual
                :build-visual-layout
		)

  ;; display-map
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
		:source->display
		
		:make-identity-map-entry
		:dump-display-map-entry
		)
  
  (:export
   
   :math-fragment-edit-position
   :fragment-edit-position
   
   :text-fragment-at-boundary
   :fragments-at-position
   :fragment-caret-offset-x
   :fragment-caret-offset-y

   :fragment-active-site
   
   :layout-buffer
   ))

(in-package :gl-editor.core.state-dependents.layout)

;; helpers

(defun fragment-active-site (frag logical-col)

  (let* ((segment
           (visual-fragment-segment frag))

         (layout
           (math-segment-layout
             segment
             *atlas*))

         (math-offset
           (- logical-col
              (visual-fragment-logical-start frag))))

    ;;(format t "~&FRAGMENT-ACTIVE-SITE: ~A~%" math-offset)
    
    (lookup-math-caret-site
      layout
      math-offset)))

(defun math-fragment-edit-position
    (frag logical-col)

  (let ((site
         (fragment-active-site
          frag
	  logical-col)))

    (when site
      (+ (+ (length "@math{")
	    (visual-fragment-source-start frag))
	 (math-caret-site-offset site)))))

(defun fragment-edit-position
    (frag logical-col)

  (typecase
      (visual-fragment-segment frag)

    (math-segment
     (math-fragment-edit-position
      frag
      logical-col))

    (t
     (fragment-logical->source
      frag
      logical-col))))

;; layout

(defun visual-row-render-top (row)
  (- (visual-row-baseline row)
     (visual-row-ascent row)))


(defun visual-row-render-bottom (row)
  (+ (visual-row-baseline row)
     (visual-row-descent row)))


(defun visual-row-render-height (row)
  (visual-row-height row))

(defun text-fragment-at-boundary (candidates affinity logical-col)
  (find-if
   (lambda (frag)
     (let ((segment (visual-fragment-segment frag)))
       (and (typep segment 'text-segment)
            (case affinity
              (:text-before-math
               (= logical-col
                  (visual-fragment-logical-end frag)))
              (:text-after-math
               (= logical-col
                  (visual-fragment-logical-start frag)))
              (otherwise nil)))))
   candidates))

(defun fragments-at-position (frags logical-line logical-col)
  (let ((result nil))

    (loop for frag across frags
          do

          (when (and (= logical-line
                        (visual-fragment-logical-line frag))

                     ;; normal ownership
                     (or

                      (and (>= logical-col
                               (visual-fragment-logical-start frag))
                           (<= logical-col
                              (visual-fragment-logical-end frag)))


                      ;; zero width fragments
                      (and (= logical-col
				   (visual-fragment-logical-start frag))
			   (= (visual-fragment-logical-start frag)
				   (visual-fragment-logical-end frag)))))

            (push frag result)))

    (nreverse result)))

(defun fragment-caret-offset-x (frag logical-col char-width atlas)

  (let ((segment (visual-fragment-segment frag)))
    (typecase segment
      ;; --------------------------------------------------
      ;; TEXT
      ;; --------------------------------------------------

      (boundary
       0)
      
      (segment-boundary
       0)

      (intra-segment-boundary
       0)
      
      (text-segment
       (progn

	 (format t
		 "~&TEXT CARET logical=~A frag-start=~A local=~A~%"
		 logical-col
		 (visual-fragment-logical-start frag)
		 (- logical-col
		    (visual-fragment-logical-start frag)))
	 
       (* (max 0
               (- logical-col
                  (visual-fragment-logical-start frag)))
          char-width)))
      
      ;; --------------------------------------------------
      ;; MATH
      ;; temporary
      ;;
      ;; For now place the caret at the start of the
      ;; rendered math fragment instead of pretending
      ;; logical positions map to char-width cells.
      ;; --------------------------------------------------

      (math-segment
       (let* ((buffer-offset
               (- logical-col
                  (visual-fragment-logical-start frag)))

	      (math-offset
	       buffer-offset)

              (ast
               (math-segment-ast segment))

              (layout
               (safe-math-layout ast atlas))

              (math-ascent
               (math-layout-ascent layout))

              (math-descent
               (math-layout-descent layout))

              (math-width
               (math-layout-width layout))

              (width
              ;;(visual-fragment-width frag))
              math-width)

              (math-height
               (+ math-ascent
                  math-descent))

              ;; Convert baseline-zero math coordinates into
              ;; top-left-relative node coordinates.
              (boxes
               (translate-boxes
                (math-layout-boxes layout)
                0
                math-ascent))

              ;; The math node's origin is its top edge.
              ;; Its local baseline is math-ascent pixels below it.
              (site
               (lookup-math-caret-site
                layout
                math-offset)))

         (format t
                 "~%******** MATH CURSOR ********~%")
         (format t
                 "~&logical-col=~A buffer-offset=~A math-offset=~A~%"
                 logical-col
                 buffer-offset
                 math-offset)

         (format t "~&CARET OFFSET=~A~%" math-offset)

         (loop for s in (math-layout-caret-sites layout)
               do
               (format t
                       "~&SITE offset=~A x=~A y=~A~%"
                       (math-caret-site-offset s)
                       (math-caret-site-pixel-x s)
                       (math-caret-site-pixel-y s))
               (format t
                       "~%SOURCE: ~A AST: ~A~%"
                       (math-segment-source segment)
                       (math-segment-ast segment)
               ))

         (format t "~&CHOSEN SITE=~S~%" site)

         (if site
             (math-caret-site-pixel-x site)
	     (visual-fragment-logical-end frag)
	     )))

      (t
       0
       ))))

(defun fragment-caret-offset-y (frag logical-col atlas)
  (let ((segment (visual-fragment-segment frag)))
    (typecase segment

      (boundary
       0)
      
      (segment-boundary
       0)

      (intra-segment-boundary
       0)
      
      (text-segment
      0)

      (math-segment
       (let* ((buffer-offset
                (- logical-col
                   (visual-fragment-logical-start frag)))
	      
              (math-offset
               buffer-offset)
	      
              (layout
                (safe-math-layout
                 (math-segment-ast segment)
                 atlas))

	      (site
                (lookup-math-caret-site
                 layout
                 math-offset)))

	 (if site
             (math-caret-site-pixel-y site)
	     (visual-fragment-logical-end frag)
	     )))

      (t
       0))))


(defun layout-buffer (editor buffer char-width line-height viewport-width atlas)
  "Build visual layout for BUFFER, store it in EDITOR, and return render nodes.


Layout is performed in content space.  Viewport and scroll transforms are
applied later by the renderer.


Text nodes continue to use the editor's existing baseline convention.
Math nodes, however, are laid out locally with their top-left corner as
the node origin.  Their math boxes therefore do not contain an additional
absolute document-space translation."


  ;; ------------------------------------------------------------
  ;; 1. Build the visual fragment layout
  ;; ------------------------------------------------------------


  (recompute-max-buffer-width editor)

  (let* ((layout
          (build-visual-layout
           buffer
           char-width
           line-height
           viewport-width
           editor
           atlas))

         (frags
          (visual-layout-fragments layout))

         (nodes
          (make-array 0
                      :adjustable t
                      :fill-pointer 0))

         (cursor
          (editor-cursor-node editor)))

    ;; ============================================================
    ;; 4. Third pass
    ;;
    ;; Convert visual fragments into render nodes.
    ;; ============================================================

    ;; Third pass A
    ;; 4a
    (let ((line-table (make-hash-table))
          (rows       (visual-layout-rows layout)))

      ;; create one line per visual row
      (maphash
       (lambda (v-row row)

	 ;; renderer-space conversion
	 ;; screen-row-top
	 ;; =
	 ;; (row-baseline - row-ascent)

	 (setf (gethash v-row line-table)
               (make-line-node
		(visual-row-render-top row)
		(visual-row-render-height row))))

       rows)

      (loop for frag across frags do

            (let* ((v-row
                    (visual-fragment-v-row frag))

                   (v-col
                    (visual-fragment-v-col-start frag))

                   (segment
                    (visual-fragment-segment frag))

                   ;; logical or
                   ;; Pixel position of the inline fragment.
                   (pos
                    ;;(* v-col char-width))
                    (visual-fragment-pos frag))

                   (row
                    (gethash
                     v-row
                     (visual-layout-rows layout)))

                   (row-top
                    (visual-row-top row))

                   (row-height
                    (visual-row-height row))

                   (row-baseline
                    (visual-row-baseline row))

                   (line-node
                    (gethash v-row line-table)))

              (format t
                      "~&ROW ~A top=~A baseline=~A bottom=~A height=~A ascent=~A descent=~A~%"
                      v-row
                      (visual-row-top row)
                      (visual-row-baseline row)
                      (visual-row-bottom row)
                      (visual-row-height row)
                      (visual-row-ascent row)
                      (visual-row-descent row))

              ;; Keep the existing behaviour for now: one line node per
              ;; fragment.  We can clean this up separately after the
              ;; inline layout is working.

              (vector-push-extend
               line-node
               nodes)

              (when segment
		(typecase segment

                  ;; ====================================================
                  ;; MATH
                  ;; ====================================================
                  (math-segment

                   (let* ((ast
                           (math-segment-ast segment))

                          ;; --------------------------------------------------------
                          ;; Layout the math exactly once.
                          ;;
                          ;; The layout is measured around a baseline of zero.
                          ;; We then translate those already-computed boxes into
                          ;; coordinates local to the math node.
                          ;; --------------------------------------------------------

                          (metrics
                           (safe-math-layout ast atlas))

                          (math-ascent
                           (math-layout-ascent metrics))

                          (math-descent
                           (math-layout-descent metrics))

                          (math-width
                           (math-layout-width metrics))

                          (math-height
                           (+ math-ascent
                              math-descent))

                          ;; Convert baseline-zero math coordinates into
                          ;; top-left-relative node coordinates.

                          (boxes
                           (translate-boxes
                            (math-layout-boxes metrics)
                            0
                            math-ascent))
			  
                          ;; The math node's origin is its top edge.
                          ;; Its local baseline is math-ascent pixels below it.
                          (math-y
                           (- row-baseline
                              math-ascent))

                          (math-node
                           (make-math-node
                            pos
                            math-y
                            math-width
                            math-height
                            boxes)))

		     #|
		     (format t "~&ABOUT TO BUILD NODE~%")
		     (format t "~&math-width=~A~%" math-width)
		     (format t "~&math-height=~A~%" math-height)
		     (format t "~&boxes-count=~A~%"
			     (length boxes))
		     (format t "~&boxes=~S~%" boxes)

		     (format t "~&RAW METRIC BOXES=~A~%"
			     (length (math-layout-boxes metrics)))
		     
		     (format t "~&TRANSLATED BOXES=~A~%"
			     (length boxes))
		     
                     (format t
                             "~&MATH NODE: x=~A y=~A width=~A height=~A~%"
                             pos
                             math-y
                             math-width
                             math-height)


                     (format t
                             "~&MATH BOXES: width=~A ascent=~A descent=~A~%"
                             math-width
                             math-ascent
                             math-descent)

		     
                     (loop for box in boxes do
                           (format t
                                   "    box kind=~S char=~S x=~A y=~A w=~A h=~A baseline=~A~%"
                                   (math-box-kind box)
                                   (math-box-char box)
                                   (math-box-x box)
                                   (math-box-y box)
                                   (math-box-width box)
                                   (math-box-height box)
                                   (math-box-baseline box)))

		     (loop for box in boxes do

			   (let ((region
				  (cond
				    ((null (math-box-char box))
				     :fraction-bar)
				    
				    ((< (math-box-y box)
					(math-box-baseline box))
				     :numerator)
				    
				    (t
				     :denominator))))
			     
			     (format t
				     "    box kind=~S char=~S region=~S x=~A y=~A w=~A h=~A baseline=~A~%"
				     (math-box-kind box)
				     (math-box-char box)
				     region
				     (math-box-x box)
				     (math-box-y box)
				     (math-box-width box)
				     (math-box-height box)
				     (math-box-baseline box))))
		     |#
                     (vector-push-extend
                      math-node
                      (node-children line-node))))

                  ;; ====================================================
                  ;; TEXT
                  ;; ====================================================
                  (text-segment

                   (let* ((text
                           (text-segment-text segment))

                          (width
                           ;;(* (length text) char-width))
                           (visual-fragment-width frag))

                          ;; Preserve the current text-node convention:
                          ;; text node Y is the row baseline.
                          (text-node
                           (make-text-node
                            pos
                            row-baseline
                            width
                            row-height
                            text)))

                     (format t "~&TEXT NODE: x=~A width=~A text=~S~%"
                             pos
                             (visual-fragment-width frag)
                             text)

                     (vector-push-extend
                      text-node
                      (node-children line-node)))))))))

    ;; ============================================================
    ;; 5. Cursor
    ;; ============================================================
    (multiple-value-bind
	  (vx vy)
	(logical->visual
	 editor
	 (editor-cursor-y editor)
	 (editor-cursor-x editor))

      (let* ((display-map
	      (visual-layout-display-map layout))
	       
	     (logical-line
              (editor-cursor-y editor))

	     (logical-col
	      (editor-cursor-x editor))
	     
             (source-col
              (editor-cursor-x editor))

	     (projected-col
              (source->display
               display-map
               source-col))

	     (candidates
              (fragments-at-position
               frags
               logical-line
               logical-col))
	     #|
	     (frag
	      (or
	       ;; At a shared boundary, prefer entering the math segment
	       ;; at its logical start.
	       (find-if
		(lambda (candidate)
		  (and (typep (visual-fragment-segment candidate)
			      'math-segment)
		       (= logical-col
			  (visual-fragment-logical-start candidate))))
		candidates)
	       
	       ;; Otherwise, retain the existing first-candidate behavior.
	       (first candidates)))
	     |#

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
	       
	       
	       ;; Normal preference for entering math at its start.
	       (find-if
		(lambda (candidate)
		  (and (typep (visual-fragment-segment candidate)
			      'math-segment)
		       (= logical-col
			  (visual-fragment-logical-start candidate))))
		candidates)

	       ;; If we just left math, choose the appropriate text fragment.
	       (text-fragment-at-boundary
		candidates
		(editor-cursor-boundary-affinity editor)
		logical-col)

	       (first candidates)))

	     
             (row
              (gethash
               vy
               (visual-layout-rows layout)))


             (row-top
              (visual-row-render-top row))


             (row-height
              (visual-row-render-height row))

	     (end (visible-line-end editor
                                    logical-line))
	     
	     (cx
              (if frag
		  (+ (visual-fragment-pos frag)
		     (fragment-caret-offset-x
                      frag
                      logical-col
                      char-width
                      atlas))
		  end))

	     (cy
	      (if frag
		  (+ row-top
		     (fragment-caret-offset-y
		      frag
		      logical-col
		      atlas))
		  end)))

	(format t
		"~&LAYOUT CURSOR-BEFORE logical=(~A,~A) visual=(~A,~A)~%"
		logical-line source-col vx vy)

	#|
	(format t "~&LAYOUT CURSOR-BEFORE: frag:~A cx:~A cy:~A row-top:~A~%"
		frag cx cy row-top)


	(loop for f across frags
	      do (format t
			 "~&  frag-before logical=[~A,~A] pos=~A width=~A f=~S~%"
			 (visual-fragment-logical-start f)
			 (visual-fragment-logical-end f)
			 (visual-fragment-pos f)
			 (visual-fragment-width f)
			 f))
	|#
	;; initial sync of position
        (setf (editor-cursor-x editor) vx)
        (setf (editor-cursor-y editor) vy)
	
	(if (and frag
		 (typep (visual-fragment-segment frag)
			'math-segment))
	    
	    (setf

	     (node-x cursor)
	     (let ((offset-x
                    (fragment-caret-offset-x
                     frag
                     logical-col
                     char-width
                     atlas)))
	       
               (if offset-x
                   (+ (visual-fragment-pos frag)
                      offset-x)
                   end
                   ))

	     (node-y cursor)
	     (let ((offset-y
                    (fragment-caret-offset-y
                     frag
                     logical-col
                     atlas)))
	       
               (if offset-y
                   (+ row-top
                      offset-y)
                   end
                   ))

	     (node-height cursor) (round (glyph-atlas-line-height atlas)))

	    (setf (node-y cursor) row-top
		  (node-height cursor) row-height)
	    )

	(setf
	 (node-x cursor) cx
	 ;;(node-y cursor) row-top
	 (node-y cursor) cy
	 (node-width cursor) char-width)
	;;(node-height cursor) row-height)
	
	(format t
		"~&LAYOUT CURSOR-AFTER logical=(~A,~A) visual=(~A,~A)~%"
		logical-line source-col vx vy)

	#|
	(when frag
	(format t "~&LAYOUT CURSOR-AFTER: frag:~A cx:~A cy:~A row-top:~A~%"
		frag cx cy row-top))


	(loop for f across frags
	      do (format t
			 "~&  frag-after logical=[~A,~A] pos=~A width=~A f=~S~%"
			 (visual-fragment-logical-start f)
			 (visual-fragment-logical-end f)
			 (visual-fragment-pos f)
			 (visual-fragment-width f)
			 f))
	|#
	(format t "~&CANDIDATES:~%")

	(loop for f in candidates
	      do
	      (format t
		      "~&  ~A [~A,~A]~%"
		      (type-of
		       (visual-fragment-segment f))
		      (visual-fragment-logical-start f)
		      (visual-fragment-logical-end f)))
	
	(vector-push-extend
	 cursor
	 nodes)))

    ;; Return render nodes.
    nodes))
