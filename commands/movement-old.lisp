(defpackage :gl-editor.commands.movement
  (:use :cl
	:gl-editor.core.config
	:gl-editor.fonts.glyph-atlas)

  (:import-from :gl-editor.core.buffer.buffer-core
                :buffer-line
                :buffer-line-count)

  (:import-from :gl-editor.core.document
		:document-line
		:document-line-segments
		:segment
		:text-segment
		:text-segment-text
		:math-segment
		:math-segment-source
		:math-segment-ast
		:math-segment-caret
		:math-caret
		:math-caret-node
		:math-caret-offset
		:math-caret-pixel-x
		:math-caret-pixel-y
		:math-caret-site
		:math-caret-site-offset
		:math-caret-site-pixel-x
		:math-caret-site-pixel-y
		:math-caret-site-region
		:math-caret-site-left
		:math-caret-site-right
		:math-caret-site-up
		:math-caret-site-down
		:math-anchor
		:math-anchor-node
		:math-anchor-x
		:math-anchor-y
		:math-anchor-region
		:math-anchor-offset
		:math-anchor-role
		:document-line-text
		:document-line-math
		:document-line-segment-count)

  (:import-from :gl-editor.core.math-logic.math-caret
		:caret-site-left
		:caret-site-right
		:caret-site-above
		:caret-site-below)

  (:import-from :gl-editor.core.editor.editor-state
                :editor-selection-mode
                :editor-wrap-mode
                :editor-buffer
                :editor-cursor-x
                :editor-cursor-y
                :editor-goal-column
                :editor-cursor-mode
                :editor-cursor-geom
                :editor-cursor-mutation
                :editor-vertical-col
                :editor-vertical-start-line
                :editor-vertical-end-line
                :editor-visual-lines
                :editor-viewport
                :editor-viewport-width
                :editor-viewport-height
                :editor-canonical-selection)

  (:import-from :gl-editor.core.state-dependents.visual-lines
                :visual-layout-fragments
                :visual-layout-default-line-height
                :visual-layout-rows
                :visual-layout-total-rows
                :visual-fragment-v-col-start
                :visual-fragment-v-col-end
		:visual-fragment-segment
		:visual-fragment-logical-line
		:visual-fragment-logical-start
		:visual-fragment-logical-end
                :logical->visual
                :visual->logical
                :find-fragment-in-row
                :prev-fragment-in-row
                :next-fragment-in-row
		:pixel-x->logical
		:pixel-y->logical)

  ;;(:import-from :gl-editor.core.state-dependents.layout)

  (:import-from :gl-editor.core.math-logic.math-lines
		   :ensure-math-segment
		   :safe-math-layout
		   :measure-segment-width
		   :lookup-math-caret-site
		   )

  (:import-from :gl-editor.core.math-logic.math-caret
		   :math-segment-layout
		   :math-offset->site
		   :math-offset->pixel-x
		   :math-offset->pixel-y
		   :pixel->math-offset
		   :math-caret-y-positions
		   :next-math-caret-y
		   :translate-caret-sites
		   :offset-caret-sites
		   :caret-site-left
		   :caret-site-right
		   :caret-site-above
		   :caret-site-below
		   :find-nearest-site-in-region
		)
  
  (:import-from :gl-editor.core.state-dependents.cursor-state
		:cursor-pixel-x
		:cursor-pixel-y
                :sync-cursor-state)

  (:import-from :gl-editor.canonical.canonical
                :canonical-selection
                :canonical-selection-active-p
                :canonical-selection-logical-start
                :canonical-selection-logical-end)

  (:import-from :gl-editor.selection.selection
                :sync-editor->canonical
                :sync-canonical->editor)

  (:import-from :gl-editor.canonical-helpers.canonical-helpers
                :%set-logical-cursor-canonical)

  (:export :%backward-pos
           :%forward-pos
           :move-left
           :move-right
           :move-up
           :move-down
           :page-up
           :page-down
           :move-word-left
           :move-word-right))

(in-package :gl-editor.commands.movement)

;;; ------------------------------------------------------------
;;; Helpers
;;; ------------------------------------------------------------

(defun %line-length (buffer line)
  (if (and (>= line 0) (< line (buffer-line-count buffer)))
      (length (buffer-line buffer line))
      0))

#+(or)
(defun %set-logical-cursor (editor x y &key (update-goal t))
  (setf (editor-cursor-x editor) x
        (editor-cursor-y editor) y)
  (when update-goal
    (setf (editor-goal-column editor) x))
  (sync-cursor-state editor :mode :logical))

;;; ------------------------------------------------------------
;;; Vertical patch helpers
;;; ------------------------------------------------------------

(defun %in-vertical-patch-p (editor)
  "Return T if cursor is inside the vertical patch geometry."
  (let ((col (editor-vertical-col editor))
        (y0  (editor-vertical-start-line editor))
        (y1  (editor-vertical-end-line editor))
        (cx  (editor-cursor-x editor))
        (cy  (editor-cursor-y editor)))
    (and col y0 y1
         (= cx col)
         (>= cy y0)
         (<= cy y1))))

(defun %exit-vertical-geometry-if-needed (editor)
  (unless (%in-vertical-patch-p editor)
    ;; leave vertical cursor geometry
    (setf (editor-cursor-geom editor) :horizontal)))

    ;; leave vertical selection mode
    ;;(when (eq (editor-selection-mode editor) :vertical)
    ;;  (setf (editor-selection-mode editor) (editor-selection-mode editor)))

    ;; clear vertical geometry
    ;;(setf (editor-vertical-col editor) nil
    ;;      (editor-vertical-start-line editor) nil
    ;;      (editor-vertical-end-line editor) nil)))

;;; ------------------------------------------------------------
;;; Pure logical movement (horizontal + vertical)
;;; ------------------------------------------------------------

;; Now with transition to the canonical

(defun math-left
    (segment offset atlas)

  (let* ((layout
           (math-segment-layout
            segment
            atlas))

         (site
           (math-offset->site
            segment
            offset
            atlas)))

    (when site
      (let ((next-site
             (caret-site-left
              layout
              site)))

        (and next-site
             (math-caret-site-offset next-site))))))

(defun move-left (editor)

  ;;(error "MOVE-LEFT")
  
  (format t "~&MOVE-LEFT CALLED~%")
  
  (when (math-left editor)
    (return-from move-left nil))
  
  (if (editor-wrap-mode editor)
      ;; VISUAL LEFT (wrap-mode ON, cross visual rows)
      (multiple-value-bind (vx vy)
          (logical->visual editor
                           (editor-cursor-y editor)
                           (editor-cursor-x editor))
	
        (let* ((layout     (editor-visual-lines editor))
	       #|
	       (frag
		(find-if
		 (lambda (f)
		   (and (= (visual-fragment-logical-line f)
			   (editor-cursor-y editor))
			(>= (editor-cursor-x editor)
			    (visual-fragment-logical-start f))
			(<= (editor-cursor-x editor)
			    (visual-fragment-logical-end f))))
		 (visual-layout-fragments layout)))
	       |#
	       (rows       (visual-layout-rows layout))
               (total-rows (visual-layout-total-rows layout))
               (cur-vy     (min vy (max 0 (1- total-rows))))
	       (frag       (find-fragment-in-row layout cur-vy vx))
	       (target-x   (cursor-pixel-x
			    editor
			    (editor-cursor-y editor)
			    (editor-cursor-x editor)))
               new-vx new-vy)
          (cond
            ;; normal left within row
            ((> vx 0)
             (setf new-vx (1- vx)
                   new-vy cur-vy))
            ;; at column 0 → go to previous visual row if possible
            ((> cur-vy 0)
             (let* ((prev-vy   (1- cur-vy))
                    (row-frags (gethash prev-vy rows)))
               (if (and row-frags (> (length row-frags) 0))
                   (let* ((last-frag-index (aref row-frags (1- (length row-frags))))
                          (last-frag       (aref (visual-layout-fragments layout)
                                                 last-frag-index))
                          ;; last visual column inside that fragment
                          (last-col        (1- (visual-fragment-v-col-end last-frag))))
                     (setf new-vy prev-vy
                           new-vx last-col))
                   ;; no fragments → stay where we are
                   (setf new-vy cur-vy
                         new-vx vx))))
            ;; top-left of buffer → stay
            (t
             (setf new-vx vx
                   new-vy cur-vy)))
          (multiple-value-bind (lx ly)
              (visual->logical editor new-vy new-vx)
	    (visual->logical editor new-vy new-vx)
	    ;;(pixel-x->logical editor new-vy target-x)
            ;;(%set-logical-cursor editor lx ly))))
            (%set-logical-cursor-canonical editor lx ly))))
      ;; LOGICAL LEFT (wrap-mode OFF)
      (let* ((buf (editor-buffer editor))
             (lx  (editor-cursor-x editor))
             (ly  (editor-cursor-y editor)))
        (cond
          ((> lx 0)
           ;;(%set-logical-cursor editor (1- lx) ly))
           (%set-logical-cursor-canonical editor (1- lx) ly))
          ((> ly 0)
           (let ((prev-len (%line-length buf (1- ly))))
             ;;(%set-logical-cursor editor prev-len (1- ly))))
             (%set-logical-cursor-canonical editor prev-len (1- ly))))
          (t
           ;;(%set-logical-cursor editor lx ly))))
           (%set-logical-cursor-canonical editor lx ly))))
      )
  (setf (editor-cursor-mutation editor) :move-left)
  (%exit-vertical-geometry-if-needed editor))

(defun math-right
    (segment offset atlas)

  (let* ((layout
           (math-segment-layout
            segment
            atlas))

         (site
           (math-offset->site
            segment
            offset
            atlas)))

    (when site
      (let ((next-site
             (caret-site-right
              layout
              site)))

        (and next-site
             (math-caret-site-offset next-site))))))

(defun move-right (editor)

  ;;(error "MOVE-RIGHT")
  
  (format t "~&MOVE-RIGHT CALLED~%")
  
  (when (math-right editor)
    (return-from move-right nil))
  
  (if (editor-wrap-mode editor)
      ;; VISUAL RIGHT (wrap-mode ON, cross visual rows)
      (multiple-value-bind (vx vy)
          (logical->visual editor
                           (editor-cursor-y editor)
                           (editor-cursor-x editor))
	
        (let* ((layout     (editor-visual-lines editor))
               (rows       (visual-layout-rows layout))
               (total-rows (visual-layout-total-rows layout))
               (cur-vy     (min vy (max 0 (1- total-rows))))
               (next-vy    (1+ cur-vy))
	       #|
	       (frag
		(find-if
		 (lambda (f)
		   (and (= (visual-fragment-logical-line f)
			   (editor-cursor-y editor))
			(>= (editor-cursor-x editor)
			    (visual-fragment-logical-start f))
			(<= (editor-cursor-x editor)
			    (visual-fragment-logical-end f))))
		 (visual-layout-fragments layout)))
	       |#
	       (frag       (find-fragment-in-row layout cur-vy vx))
	       (target-x   (cursor-pixel-x
			    editor
			    (editor-cursor-y editor)
			    (editor-cursor-x editor)))
               (row-frags  (gethash next-vy rows))
               new-vx new-vy)
	  
          (cond
            ;; inside fragment → move right within row
            ((and frag
                  (< vx (visual-fragment-v-col-end frag)))
             (setf new-vx (1+ vx);;(1+ vx)
                   new-vy cur-vy))
            ;; at end of fragment/row → go to first column of next visual row
            ((< cur-vy (1- total-rows))
               (if (and row-frags (> (length row-frags) 0))
                   (setf new-vy next-vy
                         new-vx 0)
                   ;; no fragments → stay
                   (setf new-vy cur-vy
                         new-vx vx)))
            ;; bottom-right of buffer → stay
            (t
             (setf new-vx vx;;(1+ vx)
                   new-vy cur-vy)))
          (multiple-value-bind (lx ly)
              (visual->logical editor new-vy new-vx)
	    (visual->logical editor new-vy new-vx)
	    ;;(pixel-x->logical editor new-vy target-x)
            ;;(%set-logical-cursor editor lx ly))))
            (%set-logical-cursor-canonical editor lx ly)
	    (format t
		    "~&SET CURSOR -> ~A~%"
		    lx)
	    )))
      ;; LOGICAL RIGHT (wrap-mode OFF)
      (let* ((buf (editor-buffer editor))
             (lx  (editor-cursor-x editor))
             (ly  (editor-cursor-y editor))
             (len (%line-length buf ly)))
        (cond
          ((< lx len)
           (%set-logical-cursor-canonical editor (1+ lx) ly))
          ((< ly (1- (buffer-line-count buf)))
           (%set-logical-cursor-canonical editor 0 (1+ ly)))
          (t
           (%set-logical-cursor-canonical editor lx ly))))
      )
  (setf (editor-cursor-mutation editor) :move-right)
  (%exit-vertical-geometry-if-needed editor))

(defun math-up
    (segment offset atlas)

  (let* ((layout
           (math-segment-layout
            segment
            atlas))

         (site
           (math-offset->site
            segment
            offset
            atlas)))

    (when site
      (let ((next-site
             (caret-site-up
              layout
              site)))

        (and next-site
             (math-caret-site-offset next-site))))))

(defun move-up (editor)

  (format t "~&>>> MOVE-UP CALLED <<<~%")

  (when (math-up editor)
    (return-from move-up nil))
  
  (if (editor-wrap-mode editor)
      
      ;; VISUAL CURSOR MOVEMENT (wrap-mode ON, row-based)
      (multiple-value-bind (vx vy)
          (logical->visual editor
                           (editor-cursor-y editor)
                           (editor-cursor-x editor))
        (let* ((layout     (editor-visual-lines editor))
               (total-rows (visual-layout-total-rows layout))
               (cur-vy     (min vy (max 0 (1- total-rows))))
               (new-vy     (max 0 (1- cur-vy)))
	       (frag
		(find-if
		 (lambda (f)
		   (and (= (visual-fragment-logical-line f)
			   (editor-cursor-y editor))
			(>= (editor-cursor-x editor)
			    (visual-fragment-logical-start f))
			(<= (editor-cursor-x editor)
			    (visual-fragment-logical-end f))))
		 (visual-layout-fragments layout)))
	       (target-x   (cursor-pixel-x
			    editor
			    (editor-cursor-y editor)
			    (editor-cursor-x editor)))
	       (target-y   (cursor-pixel-y
			    editor
			    (editor-cursor-y editor)
			    (editor-cursor-x editor)))
	       (math-target-y
		   (next-math-caret-y
		    frag
		    *atlas*
		    target-y
		    :up)))

	      (format t
		      "~&MATH TARGET Y: ~S~%"
		      math-target-y)

	      (when math-target-y
		(setf target-y math-target-y))

          (setf new-vy (min new-vy (1- total-rows)))
          (multiple-value-bind (lx ly)
              ;;(visual->logical editor new-vy vx)
	      (pixel-y->logical editor new-vy target-y target-x)
            ;;(%set-logical-cursor editor lx ly))))
            (%set-logical-cursor-canonical editor lx ly))))
      ;; LOGICAL MOVEMENT (wrap-mode OFF)
      (let* ((buf (editor-buffer editor))
             (lx  (editor-cursor-x editor))
             (ly  (editor-cursor-y editor)))
        (if (> ly 0)
            (let* ((prev-len (%line-length buf (1- ly)))
                   (new-x   (min lx prev-len)))
              ;;(%set-logical-cursor editor new-x (1- ly)))
              (%set-logical-cursor-canonical editor new-x (1- ly)))
            ;;(%set-logical-cursor editor lx ly))))
            (%set-logical-cursor-canonical editor lx ly))))

  (setf (editor-cursor-mutation editor) :move-up)
  (%exit-vertical-geometry-if-needed editor))

(defun math-down
    (segment offset atlas)

  (let* ((layout
           (math-segment-layout
            segment
            atlas))

         (site
           (math-offset->site
            segment
            offset
            atlas)))

    (when site
      (let ((next-site
             (caret-site-down
              layout
              site)))

        (and next-site
             (math-caret-site-offset next-site))))))

(defun move-down (editor)

  (format t "~&>>> MOVE-DOWN CALLED <<<~%")

  (when (math-down editor)
    (return-from move-down nil))
  
  (if (editor-wrap-mode editor)

      ;; VISUAL CURSOR MOVEMENT (wrap-mode ON, row-based)
      (multiple-value-bind (vx vy)
          (logical->visual editor
                           (editor-cursor-y editor)
                           (editor-cursor-x editor))
        (let* ((layout     (editor-visual-lines editor))
               (total-rows (visual-layout-total-rows layout))
               (cur-vy     (min vy (max 0 (1- total-rows))))
               (new-vy     (min (1+ cur-vy) (1- total-rows)))
	       (target-x
		           (cursor-pixel-x
			    editor
			    (editor-cursor-y editor)
			    (editor-cursor-x editor)))
	       (target-y   (cursor-pixel-y
			    editor
			    (editor-cursor-y editor)
			    (editor-cursor-x editor))))
	  
          (multiple-value-bind (lx ly)
              ;;(visual->logical editor new-vy vx)
	      ;;(visual->logical editor new-vy vx)
	      (pixel-y->logical editor new-vy (1+ target-y) target-x)
            ;;(%set-logical-cursor editor lx ly))))
            (%set-logical-cursor-canonical editor lx ly))))
      ;; LOGICAL MOVEMENT (wrap-mode OFF)
      (let* ((buf    (editor-buffer editor))
             (lx     (editor-cursor-x editor))
             (ly     (editor-cursor-y editor))
             (nlines (buffer-line-count buf)))
        (if (< ly (1- nlines))
            (let* ((next-len (%line-length buf (1+ ly)))
                   (new-x   (min lx next-len)))
              ;;(%set-logical-cursor editor new-x (1+ ly)))
              (%set-logical-cursor-canonical editor new-x (1+ ly)))
            ;;(%set-logical-cursor editor lx ly))))
            (%set-logical-cursor-canonical editor lx ly))))

  (setf (editor-cursor-mutation editor) :move-down)
  (%exit-vertical-geometry-if-needed editor))

(defun page-down (editor)
  (let* ((vp   (editor-viewport editor))
         (rows (floor (/ (editor-viewport-height vp)
                         ;;(visual-layout-default-line-height (editor-visual-lines editor))
			 (round (glyph-atlas-line-height *atlas*))
			 )))
         (new-y (+ (editor-cursor-y editor) rows)))
    #|
    (setf (editor-cursor-y editor)
          (min new-y (1- (buffer-line-count (editor-buffer editor)))))
    (setf (editor-cursor-mutation editor) :move)
    (sync-cursor-state editor)))
    |#
    (%set-logical-cursor-canonical editor
                                   (editor-cursor-x editor)
                                   (min new-y (1- (buffer-line-count (editor-buffer editor)))))
    (setf (editor-cursor-mutation editor) :move)))


(defun page-up (editor)
  (let* ((vp   (editor-viewport editor))
         (rows (floor (/ (editor-viewport-height vp)
                         ;;(visual-layout-default-line-height (editor-visual-lines editor))
			 (round (glyph-atlas-line-height *atlas*))
			 )))
         (new-y (- (editor-cursor-y editor) rows)))
    #|
    (setf (editor-cursor-y editor)
          (max new-y 0))
    (setf (editor-cursor-mutation editor) :move)
    (sync-cursor-state editor)))
    |#
    (%set-logical-cursor-canonical editor
                                   (editor-cursor-x editor)
                                   (max new-y 0))
    (setf (editor-cursor-mutation editor) :move)))

;;; ------------------------------------------------------------
;;; Word-wise movement (logical)
;;; ------------------------------------------------------------

(defun %whitespace-char-p (ch)
  (or (char= ch #\Space)
      (char= ch #\Tab)))

(defun %forward-pos (editor x y)
  (if (editor-wrap-mode editor)
      ;; VISUAL forward movement (wrap across rows)
      (multiple-value-bind (vx vy)
          (logical->visual editor y x)
        (let* ((layout     (editor-visual-lines editor))
               (rows       (visual-layout-rows layout))
               (total-rows (visual-layout-total-rows layout))
               (cur-vy     (min vy (max 0 (1- total-rows))))
               (frag       (find-fragment-in-row layout cur-vy vx)))
          (cond
            ;; inside fragment → move right
            ((and frag
                  (< vx (1- (visual-fragment-v-col-end frag))))
             (let ((new-vx (1+ vx)))
               (multiple-value-bind (lx ly)
                   (visual->logical editor cur-vy new-vx)
                 (values lx ly t)))
             )
            ;; at end of row → go to first column of next row
            ((< cur-vy (1- total-rows))
             (let* ((next-vy   (1+ cur-vy))
                    (row-frags (gethash next-vy rows)))
               (if (and row-frags (> (length row-frags) 0))
                   (multiple-value-bind (lx ly)
                       (visual->logical editor next-vy 0)
                     (values lx ly t))
                   (values x y nil))))
            ;; bottom-right → no movement
            (t
             (values x y nil))))
      ;; LOGICAL forward movement
      (let* ((buf  (editor-buffer editor))
             (nlines (buffer-line-count buf)))
        (if (>= y nlines)
            (values x y nil)
            (let* ((line (buffer-line buf y))
                   (len  (length line)))
              (cond
                ((< x len)
                 (values (1+ x) y t))
                ((< y (1- nlines))
                 (values 0 (1+ y) t))
                (t
                 (values x y nil)))))))))

(defun %backward-pos (editor x y)
  (if (editor-wrap-mode editor)
      ;; VISUAL backward movement (wrap across rows)
      (multiple-value-bind (vx vy)
          (logical->visual editor y x)
        (let* ((layout     (editor-visual-lines editor))
               (rows       (visual-layout-rows layout))
               (total-rows (visual-layout-total-rows layout))
               (cur-vy     (min vy (max 0 (1- total-rows))))
               (frag       (find-fragment-in-row layout cur-vy vx)))
          (cond
            ;; inside fragment and not at its start → move left
            ((and frag
                  (> vx (visual-fragment-v-col-start frag)))
             (let ((new-vx (1- vx)))
               (multiple-value-bind (lx ly)
                   (visual->logical editor cur-vy new-vx)
                 (values lx ly t))))
            ;; at start of row → go to last column of previous row
            ((> cur-vy 0)
             (let* ((prev-vy   (1- cur-vy))
                    (row-frags (gethash prev-vy rows)))
               (if (and row-frags (> (length row-frags) 0))
                   (let* ((last-frag-index (aref row-frags (1- (length row-frags))))
                          (last-frag       (aref (visual-layout-fragments layout)
                                                 last-frag-index))
                          (last-col        (1- (visual-fragment-v-col-end last-frag))))
                     (multiple-value-bind (lx ly)
                         (visual->logical editor prev-vy last-col)
                       (values lx ly t)))
                   (values x y nil))))
            ;; top-left → no movement
            (t
             (values x y nil))))
      ;; LOGICAL backward movement (unchanged)
      (cond
        ((> x 0)
         (values (1- x) y t))
        ((> y 0)
         (let* ((py   (1- y))
                (plen (length (buffer-line (editor-buffer editor) py))))
           (values plen py t)))
        (t
         (values x y nil))))))

(defun %char-at (buffer x y)
  (let* ((nlines (buffer-line-count buffer)))
    (if (or (< y 0) (>= y nlines))
        nil
        (let* ((line (buffer-line buffer y))
               (len  (length line)))
          (if (or (< x 0) (>= x len))
              nil
              (char line x))))))

(defun move-word-right (editor)
  (let* ((buf (editor-buffer editor))
         (x   (editor-cursor-x editor))
         (y   (editor-cursor-y editor)))
    ;; ensure progress
    (multiple-value-bind (nx ny moved-p)
        (%forward-pos editor x y)
      (unless moved-p
        (return-from move-word-right
          ;;(sync-cursor-state editor :mode :logical)))
          (%set-logical-cursor-canonical editor x y)))
      (setf x nx y ny))
    ;; scan until word start
    (loop
      (let* ((ch  (%char-at buf x y))
             (pch (multiple-value-bind (px py moved-p)
                      (%backward-pos editor x y)
                    (declare (ignore moved-p))
                    (%char-at buf px py))))
        (cond
          ((null ch) (return))
          ((and (not (%whitespace-char-p ch))
                (or (null pch)
                    (%whitespace-char-p pch)))
           (return))
          (t
           (multiple-value-bind (nx ny moved-p)
               (%forward-pos editor x y)
             (unless moved-p (return))
             (setf x nx y ny))))))

    ;;(%set-logical-cursor editor x y)
    (%set-logical-cursor-canonical editor x y)
    (setf (editor-cursor-mutation editor) :move-word-right)
    (%exit-vertical-geometry-if-needed editor)))

(defun move-word-left (editor)
  (let* ((buf (editor-buffer editor))
         (x   (editor-cursor-x editor))
         (y   (editor-cursor-y editor)))
    ;; ensure progress
    (multiple-value-bind (nx ny moved-p)
        (%backward-pos editor x y)
      (unless moved-p
        (return-from move-word-left
          ;;(sync-cursor-state editor :mode :logical)))
          (%set-logical-cursor-canonical editor x y)))
      (setf x nx y ny))
    ;; scan backward until word start
    (loop
      (let* ((ch  (%char-at buf x y))
             (pch (multiple-value-bind (px py moved-p)
                      (%backward-pos editor x y)
                    (declare (ignore moved-p))
                    (%char-at buf px py))))
        (cond
          ((null ch) (return))
          ((and (not (%whitespace-char-p ch))
                (or (null pch)
                    (%whitespace-char-p pch)))
           (return))
          (t
           (multiple-value-bind (nx ny moved-p)
               (%backward-pos editor x y)
             (unless moved-p (return))
             (setf x nx y ny))))))

    ;;(%set-logical-cursor editor x y)
    (%set-logical-cursor-canonical editor x y)
    (setf (editor-cursor-mutation editor) :move-word-left)
    (%exit-vertical-geometry-if-needed editor)))
