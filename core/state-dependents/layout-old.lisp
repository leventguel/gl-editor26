(defpackage :gl-editor.core.state-dependents.layout 
  (:use :cl 
        :gl-editor.core.buffer.buffer-core 
        :gl-editor.core.nodes) 
  (:import-from :gl-editor.core.document 
                :text-segment 
                :text-segment-text 
                :math-segment 
                :math-segment-ast) 
  (:import-from :gl-editor.fonts.glyph-atlas 
                :atlas 
                :glyph-atlas-ascent 
                :glyph-atlas-descent) 
  ;; math nodes 
  (:import-from :gl-editor.core.math-engine.nodes 
                :math-ast-node) 
  ;; math box placement 
  (:import-from :gl-editor.core.math-engine.math-placement 
                :math-box-x 
                :math-box-y 
                :math-box-width 
                :math-box-height 
                :math-box-baseline 
                :math-box-y) 
  ;; math ast node layout 
  (:import-from :gl-editor.core.math-engine.math-layout 
                :layout-math-node) 
  ;; math parser 
  (:import-from :gl-editor.core.math-engine.parser 
                :parse-math-inline) 
  (:import-from :gl-editor.core.editor.editor-state 
                :editor-cursor-node 
                :editor-cursor-x 
                :editor-cursor-y 
                :editor-visual-lines 
                :editor-scroll-x 
                :editor-scroll-y 
                :editor-max-buffer-width 
                :recompute-max-buffer-width) 
  (:import-from :gl-editor.core.state-dependents.visual-lines 
                :visual-layout-line-height 
                :build-visual-layout 
                :visual-layout-fragments 
                :visual-layout-rows 
                :visual-layout-row-tops 
                :visual-layout-row-baselines 
                :visual-layout-row-heights 
                :visual-fragment-v-row 
                :visual-fragment-v-col-start 
                :visual-fragment-segment 
                :visual-fragment-frags-above 
                :visual-fragment-frags-below 
                :visual-fragment-baseline-offset 
                :logical->visual) 
  (:export :layout-buffer)) 

(in-package :gl-editor.core.state-dependents.layout) 

(defun layout-buffer (editor buffer char-width line-height viewport-width atlas) 
  "Build visual layout for BUFFER, store it in EDITOR, and return render nodes. 
   Layout is pure content-space; viewport and scroll offsets are applied in rendering." 
  
  (recompute-max-buffer-width editor) 
  
  (let* ((layout (build-visual-layout buffer char-width line-height viewport-width editor)) 
         (frags  (visual-layout-fragments layout)) 
         (nodes  (make-array 0 :adjustable t :fill-pointer 0)) 
         (cursor (editor-cursor-node editor)))
    
    ;; First pass: compute per-fragment metrics (above/below/baseline-offset) 
    (loop for frag across frags do 
          (let* ((v-row (visual-fragment-v-row frag)) 
                 (line-height (visual-layout-line-height layout)) 
                 (y-top (* v-row line-height)) 
                 (baseline (+ y-top (glyph-atlas-ascent atlas))) 
                 (segment (visual-fragment-segment frag))) 
            (if segment 
                (typecase segment 
                  (math-segment 
                   ;; math fragment: measure boxes relative to baseline 
                   (let* ((x 0) ;; we only care about vertical metrics here 
                          (source (math-segment-ast segment)) 
                          (ast    (parse-math-inline source)) 
                          (boxes (layout-math-node (math-ast-node ast) atlas x baseline)) 
                          (frag-baseline (reduce #'max boxes :key #'math-box-baseline)) 
                          (frag-top      (reduce #'min boxes :key #'math-box-y)) 
                          (frag-bottom   (reduce #'max boxes 
                                                 :key (lambda (b) 
                                                        (+ (math-box-y b) 
                                                           (math-box-height b))))) 
                          (frags-above   (- frag-baseline frag-top)) 
                          (frags-below   (- frag-bottom frag-baseline)) 
                          (baseline-offset (- frag-baseline baseline))) 
                     (setf (visual-fragment-frags-above frag) frags-above 
                           (visual-fragment-frags-below frag) frags-below 
                           (visual-fragment-baseline-offset frag) baseline-offset))) 
                  (text-segment 
                   ;; text fragment: use atlas ascent/descent 
                   (let* ((ascent (glyph-atlas-ascent atlas)) 
                          (descent (glyph-atlas-descent atlas))) 
                     (setf (visual-fragment-frags-above frag) ascent 
                           (visual-fragment-frags-below frag) (- descent) 
                           (visual-fragment-baseline-offset frag) 0))))))) 
    
    ;; Store visual layout in editor 
    (setf (editor-visual-lines editor) layout) 
    
    ;; Second pass: compute row metrics 
    ;; new frags above/below and dynamic rows concept 
    (let ((row-tops (visual-layout-row-tops layout)) 
          (row-baselines (visual-layout-row-baselines layout)) 
          (row-heights (visual-layout-row-heights layout)) 
          (rows (visual-layout-rows layout)) 
          (line-height (visual-layout-line-height layout)))
      (maphash 
       (lambda (v-row frag-indices) 
         (let ((max-above 0) 
               (max-below 0) 
               (max-baseline-offset 0)) 
           ;; scan fragments in this row 
           (loop for frag-index across frag-indices do 
                 (let* ((frag (aref (visual-layout-fragments layout) frag-index)) 
                        (fa (visual-fragment-frags-above frag)) 
                        (fb (visual-fragment-frags-below frag)) 
                        (bo (visual-fragment-baseline-offset frag))) 
                   (setf max-above (max max-above (+ fa bo))) 
                   (setf max-below (max max-below (- fb bo))) 
                   (setf max-baseline-offset (max max-baseline-offset bo)))) 
	   
           ;; compute row baseline, top, height 
           ;; canonical baseline for this row: same as first pass 
           (let* ((line-height (visual-layout-line-height layout)) 
                  (y-top (* v-row line-height)) 
                  (base-baseline (+ y-top (glyph-atlas-ascent atlas))) 
                  (row-baseline (+ base-baseline max-baseline-offset)) 
                  (row-top (- row-baseline max-above)) 
                  (row-height (+ max-above max-below))) 
	     
             (setf (gethash v-row row-baselines) row-baseline) 
             (setf (gethash v-row row-tops) row-top) 
             (setf (gethash v-row row-heights) row-height)))) 
       rows))
    
    ;; Third pass: build nodes 
    ;; Build node tree: line-node → child text-node / math-node 
    (loop for frag across frags do 
	  
          (let* ((line-height (visual-layout-line-height layout)) 
                 (ascent      (glyph-atlas-ascent atlas)) 
                 (descent     (glyph-atlas-descent atlas)) 
                 (v-row       (visual-fragment-v-row frag)) 
                 (v-col       (visual-fragment-v-col-start frag)) 
                 (segment     (visual-fragment-segment frag)) 
		 
                 ;; PURE CONTENT-SPACE POSITIONS 
                 ;;(y (* v-row line-height)) 
                 (y-top (* v-row line-height)) 
		 
                 ;; canonical baseline for this visual row 
                 ;;(baseline (+ y-top (- ascent descent))) 
                 (baseline (+ y-top ascent)) 
		 
                 ;; x stays as before 
                 (x (* v-col char-width)) 
                 (row-top (gethash v-row (visual-layout-row-tops layout))) 
                 (row-height (gethash v-row (visual-layout-row-heights layout))) 
                 (row-baseline (gethash v-row (visual-layout-row-baselines layout))) 
                 (line-node (make-line-node row-top row-height))) 
	    
            ;; push the line-node first 
            (vector-push-extend line-node nodes) 
	    
            (if segment 
                (typecase segment 
                  (math-segment 
                   ;; now create math-node 
		   
                   ;; ------------------------- 
                   ;; MATH FRAGMENT → math node 
                   ;; ------------------------- 
                   (let* ((source (math-segment-ast segment)) 
                          (ast    (parse-math-inline source)) 
                          (boxes (layout-math-node (math-ast-node ast) atlas x row-baseline)) 
                          ;; compute bounding box 
                          (min-x (reduce #'min boxes :key #'math-box-x)) 
                          (max-x (reduce #'max boxes 
                                         :key (lambda (b) 
                                                (+ (math-box-x b) 
                                                   (math-box-width b))))) 
                          (min-y (reduce #'min boxes :key #'math-box-y)) 
                          (max-y (reduce #'max boxes 
                                         :key (lambda (b) 
                                                (+ (math-box-y b) 
                                                   (math-box-height b))))) 
                          (mw (- max-x min-x)) 
                          (mh (- max-y min-y)) 
			  
                          ;;(mw (reduce #'max boxes :key #'math-box-width)) 
                          ;;(mh (reduce #'max boxes :key #'math-box-height)) 
                          ;;(math-node (make-math-node x y-top mw mh boxes)) 
                          (math-node (make-math-node x row-baseline mw mh boxes)) 
                          ) 
                     (vector-push-extend math-node (node-children line-node)))) 
		  
                  (text-segment 
		   
                   ;; not math node (default to text) 
		   
                   ;; now create text-node 
		   
                   ;; ------------------------- 
                   ;; TEXT FRAGMENT → text node 
                   ;; ------------------------- 
                   (let* ((text (text-segment-text segment)) 
                          (w (* (length text) char-width)) 
                          ;;(text-node (make-text-node x y-top w line-height text)) 
                          (text-node (make-text-node x row-baseline w row-height text)) 
                          ) 
                     (vector-push-extend text-node (node-children line-node)))))))) 
    
    ;; Cursor placement (content-space) 
    (multiple-value-bind (vx vy) 
        (logical->visual editor 
                         (editor-cursor-y editor) 
                         (editor-cursor-x editor)) 
      
      (let* ((cx (* vx char-width)) 
             ;;(cy (* vy line-height)) 
             (row-top (gethash vy (visual-layout-row-tops layout))) 
             (row-height (gethash vy (visual-layout-row-heights layout))) 
             (row-baseline (gethash vy (visual-layout-row-baselines layout))) 
             ) 
	
        (setf (node-x cursor) cx 
              ;;(node-y cursor) cy 
              (node-y cursor) row-top 
              (node-width cursor) char-width 
              ;;(node-height cursor) line-height) 
              (node-height cursor) row-height) 
	
        (vector-push-extend cursor nodes))) 
    
    nodes))
