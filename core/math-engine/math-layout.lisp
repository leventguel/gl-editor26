(defpackage :gl-editor.core.math-engine.math-layout
  (:use :cl
        :gl-editor.fonts.glyph-atlas
        :gl-editor.core.math-engine.math-placement)
  
  (:import-from :gl-editor.core.document
		:boundary
		:make-boundary
		:boundary-type

		:internal-boundary
		:make-internal-boundary
		:internal-boundary-boundary-type
		:internal-boundary-kind
		:internal-boundary-target-node
				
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
		)

  (:import-from :gl-editor.core.math-engine.nodes
                :math-row
                :make-math-row
                :math-row-items
                :math-row-p
                :make-math-row-items
		:math-linebreak
		:make-math-linebreak
		:math-linebreak-p
                :math-ast
                :math-ast-node
                :math-ast-p
                :make-math-ast
                :math-glyph
                :make-math-glyph
                :math-glyph-char
                :math-glyph-p
                :math-sup
                :make-math-sup
                :math-sup-base
                :math-sup-script
                :math-sup-p
                :math-sub
                :make-math-sub
                :math-sub-base
                :math-sub-script
                :math-sub-p
                :math-frac
                :make-math-frac
                :math-frac-numerator
                :math-frac-denominator
                :math-frac-p
                :math-sqrt
                :make-math-sqrt
                :math-sqrt-inner
                :math-sqrt-p
                :math-op
                :make-math-op
                :math-op-char
                :math-op-p
                :mrow
                :mg
                :msup
                :msub
                :mfrac
                :msqrt
                :mop
                :math-children)

  (:import-from :gl-editor.core.math-engine.caret-sites
		:make-math-caret-site
                :math-caret-site-offset
                :math-caret-site-pixel-x
                :math-caret-site-pixel-y
		:math-caret-site-region
		:translate-caret-sites
                :offset-caret-sites
		)
  
  (:import-from :gl-editor.core.math-engine.math-placement
		:math-region
		:make-math-region
		:math-region-type
		:math-region-start-site
		:math-region-end-site
		:math-region-min-x
		:math-region-min-y
		:math-region-max-x
		:math-region-max-y)
  (:export
   :compute-math-layout
   :layout-math-node
   ))

(in-package :gl-editor.core.math-engine.math-layout)

;; AST version
(defun compute-math-layout (node atlas x baseline)

  (cond

    ;; ------------------------------------------------------------
    ;; Glyph
    ;; ------------------------------------------------------------

    ((math-glyph-p node)
     (make-glyph-layout
      atlas
      (math-glyph-char node)
      x
      baseline))

    ;; ------------------------------------------------------------
    ;; Linebreak
    ;; ------------------------------------------------------------

    #|
    ((math-linebreak-p node)
     (make-glyph-layout
      atlas
      #\Space
      x
      baseline))
    |#
    ;; ------------------------------------------------------------
    ;; Row
    ;; ------------------------------------------------------------

    ((math-row-p node)
     (let ((cur-x x)
	   (cur-baseline baseline)
	   (max-width 0)
           (boxes '())
	   (carets '())
           (ascent 0)
           (descent 0)
	   (offset 0)
	   (line-height 40)
	   (item-index 0))

       (dolist (item (math-row-items node))
	 
	 (format t "~&ROW ITEM=~S~%" item)

	 (cond

	   ((math-linebreak-p item)
	    
	    (setf max-width
		  (max max-width
                       (- cur-x x)))
	    
	    (setf cur-x x)
	    
	    (incf cur-baseline line-height))

	   (t
	    
	    (let ((layout
                   (compute-math-layout
                    item
                    atlas
                    cur-x
                    baseline)))
	      
              ;; IMPORTANT:
              ;; use layout width, not the last box's right edge.
              (incf cur-x
                    (math-layout-width layout))
	      
              (setf ascent
                    (max ascent
			 (math-layout-ascent layout)))
	      
              (setf descent
                    (max descent
			 (math-layout-descent layout)))
	      
              (setf boxes
                    (nconc boxes
                           (math-layout-boxes layout)))
	      
	      ;; Caret sites
	      
	      (dolist (site (math-layout-caret-sites layout))
		;; Skip the first site of every child after the first:
		;; it is the same boundary as the previous child's last site.
		(unless (and (> item-index 0)
			     (= (math-caret-site-offset site) 0))
		  (push
		   (make-math-caret-site
		    :offset (+ offset
			       (math-caret-site-offset site))
		    
		    :pixel-x (math-caret-site-pixel-x site)
		    :pixel-y (math-caret-site-pixel-y site)
		    :region (math-caret-site-region site))
		   carets)))
	      
	      ;; Number of document/math positions contributed
	      (incf offset
		    (1- (length (math-layout-caret-sites layout))))
	      ;;(length (math-layout-caret-sites layout)))
	      (incf item-index)))))
	   
	   (let* ((final-carets (nreverse (copy-list carets)))
		  
		  (first-site
		   (first final-carets))
		  
		  (last-site
		   (car (last final-carets)))
		  
		  )

	 #|
	 (format t "~&COMPUTE-MATH-LAYOUT ROW CARETS BEFORE RETURN~%")

	 (dolist (s final-carets)
	   (format t
		   "~& offset=~A x=~A region=~A~%"
		   (math-caret-site-offset s)
		   (math-caret-site-pixel-x s)
		   (math-caret-site-region s)))
	 |#
	 ;;(format t "~&CARETS: ~A ~%FINAL-CARETS: ~A~%" carets final-carets)
	 
       (make-math-layout
        :width (- cur-x x)
        :ascent ascent
        :descent descent
        :boxes boxes
	:caret-sites (nreverse carets)
			   
	))))

    ;; ------------------------------------------------------------
    ;; Superscript
    ;; ------------------------------------------------------------

    ((math-sup-p node)

     (let* ((base
             (compute-math-layout
              (math-sup-base node)
              atlas
              x
              baseline))

            ;; Scripts are currently glyph/row ASTs, so lay them out
            ;; initially at the same baseline and translate afterward.
            (script
             (compute-math-layout
              (math-sup-script node)
              atlas
              x
              baseline)))

       (place-superscript
        atlas
        base
        script)))


    ;; ------------------------------------------------------------
    ;; Subscript
    ;; ------------------------------------------------------------

    ((math-sub-p node)

     (let* ((base
             (compute-math-layout
              (math-sub-base node)
              atlas
              x
              baseline))

            (script
             (compute-math-layout
              (math-sub-script node)
              atlas
              x
              baseline)))

       (place-subscript
        atlas
        base
        script)))


    ;; ------------------------------------------------------------
    ;; Fraction
    ;; ------------------------------------------------------------

    ((math-frac-p node)

     (let* ((numerator
             (compute-math-layout
              (math-frac-numerator node)
              atlas
              x
              baseline))

            (denominator
             (compute-math-layout
              (math-frac-denominator node)
              atlas
              x
              baseline)))

       (place-fraction
        atlas
        numerator
        denominator
        x
        baseline)))


    ;; ------------------------------------------------------------
    ;; Square root
    ;; ------------------------------------------------------------

    ((math-sqrt-p node)

     (let ((inner
            (compute-math-layout
             (math-sqrt-inner node)
             atlas
             x
             baseline)))

       (place-radical
        atlas
        inner
        x
        baseline)))


    ;; ------------------------------------------------------------
    ;; Big operator
    ;; ------------------------------------------------------------

    ((math-op-p node)

     (place-big-operator
      atlas
      (math-op-char node)
      x
      baseline))


    ;; ------------------------------------------------------------
    ;; Unknown
    ;; ------------------------------------------------------------

    (t
     (error "Unsupported math node: ~S" node))))

(defun layout-math-node (ast atlas x baseline)
  (compute-math-layout ast atlas x baseline))
