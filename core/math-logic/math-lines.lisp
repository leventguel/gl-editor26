(defpackage :gl-editor.core.math-logic.math-lines
  (:use :cl
	:gl-editor.core.config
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
		:math-segment-entry-boundary
		:math-segment-ast
		:math-segment-exit-boundary
		:math-segment-caret

		:math-anchor
		:make-math-anchor
		:math-anchor-node
		:math-anchor-region
		:math-anchor-offset
		:math-anchor-role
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

  ;; nodes
  (:import-from :gl-editor.core.math-engine.nodes
                :math-ast-node)

  ;; parser
  (:import-from :gl-editor.core.math-engine.parser
		:parse-math-inline)

  ;; caret-sites
  (:import-from :gl-editor.core.math-engine.caret-sites
		:math-caret-site-offset
		)
  
  ;; math-placement
  (:import-from :gl-editor.core.math-engine.math-placement
		:make-math-layout
		:math-layout-width
		:math-layout-ascent
		:math-layout-descent
		:math-layout-boxes
		:math-layout-boundaries
		:math-layout-caret-sites)

  ;; math-layout
  (:import-from :gl-editor.core.math-engine.math-layout
		:layout-math-node)
  
  (:export
   :ensure-math-segment
   :safe-math-layout
   :measure-math-segment-width
   :lookup-math-caret-site
   ))

(in-package :gl-editor.core.math-logic.math-lines)

(defun ensure-math-segment (thing)
  (unless (typep thing 'math-segment)
    (error "Expected MATH-SEGMENT, got ~S"
           (type-of thing)))
  thing)

(defun safe-math-layout (source atlas &optional char-width)

  (handler-case

      (let* ((ast
               (parse-math-inline source))

             (layout
               (and ast
                    (math-ast-node ast)
                    (layout-math-node
                     (math-ast-node ast)
                     atlas
                     0
                     0))))

        layout)

    (error (e)

      (format t "~&SAFE-MATH-LAYOUT ERROR: ~A~%" e)

      (let* ((len (max 0 (length source)))
             (char-width
               (or char-width
                   (round (glyph-atlas-char-width atlas))))
             (w (* len char-width))
             (ascent (glyph-atlas-ascent atlas))
             (descent (- (glyph-atlas-descent atlas))))

        (make-math-layout
         :width w
         :ascent ascent
         :descent descent
         :boxes nil
	 :boundaries nil
         :caret-sites nil)))))

(defun measure-math-segment-width (segment atlas)

  (ensure-math-segment segment)
  
  (typecase segment

    (math-segment
     (let* ((source (math-segment-source segment))
	    (ast    (math-segment-ast segment))
	    (layout (safe-math-layout ast atlas)))
       
       (math-layout-width layout)))

    (t
     0)))

(defun lookup-math-caret-site (layout offset)
  (find offset
        (math-layout-caret-sites layout)
        :key #'math-caret-site-offset
        :test #'=))
