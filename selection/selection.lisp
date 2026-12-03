(defpackage :gl-editor.selection.selection
  (:use :cl)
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
  (:import-from :gl-editor.core.buffer.buffer-core
                :buffer-line
                :buffer-line-count)
  (:import-from :gl-editor.core.editor.editor-state
                :editor-buffer
                :editor-selection-mode
                :editor-wrap-mode
                :editor-selection-active-p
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
                :editor-vertical-col
                :editor-vertical-start-line
                :editor-vertical-end-line
                :editor-visual-lines
                :editor-rect-end-x-per-row
                :editor-canonical-selection)
  (:import-from :gl-editor.core.state-dependents.visual-lines
                :logical->visual
                :visual->logical
                :visual-layout-fragments
                :visual-layout-rows
                :visual-fragment-v-row
		:visual-fragment-segment)
  (:import-from :gl-editor.core.state-dependents.cursor-state
                :sync-cursor-state)
  (:import-from :gl-editor.canonical.canonical
                :canonical-selection
                :make-canonical-selection
                :canonical-selection-logical-start
                :canonical-selection-logical-end
                :canonical-selection-active-p
                :canonical-selection-mode
                :visual->logical-exclusive
                :logical-exclusive->visual)
  (:export
   :sync-editor->canonical
   :sync-canonical->editor
   :selection-active-p
   :start-selection
   :update-selection-end
   :clear-selection
   :selection-bounds-logical
   :selection-bounds-visual
   :selection-bounds-vertical
   :extract-selection-text-logical
   :extract-selection-text-rectangular
   :extract-selection-text-visual
   :extract-selection-text-vertical
   :linear-selection-ranges))

(in-package :gl-editor.selection.selection)

;; ----------------------------------------------------------------------
;; SYNC FUNCTIONS
;; ----------------------------------------------------------------------
;; These keep both worlds consistent:
;;
;;   sync-editor->canonical
;;       Called whenever legacy selection fields change.
;;       Updates canonical-selection to match the visual-inclusive world.
;;
;;   sync-canonical->editor
;;       Called when canonical-exclusive selection is modified and the
;;       legacy fields must reflect it (rare; used later in paste/movement).
;;

;; Semantics sync
(defun sync-editor->canonical (editor)
  (let ((canon (editor-canonical-selection editor)))
    (multiple-value-bind (y0 y1 x0 x1)
        (selection-bounds-logical editor)
      (setf (canonical-selection-logical-start canon) (cons y0 x0)
            (canonical-selection-logical-end   canon) (cons y1 x1)
            (canonical-selection-active-p      canon) (editor-selection-active-p editor)
            (canonical-selection-mode          canon) (editor-selection-mode editor)))))

(defun sync-canonical->editor (editor)
  (let* ((canon (editor-canonical-selection editor))
         (start (canonical-selection-logical-start canon))
         (end   (canonical-selection-logical-end canon)))
    (setf (editor-selection-start-y editor) (car start)
          (editor-selection-start-x editor) (cdr start)
          (editor-selection-end-y   editor) (car end)
          (editor-selection-end-x   editor) (cdr end)
          (editor-selection-active-p editor) (canonical-selection-active-p canon)
          (editor-selection-mode     editor) (canonical-selection-mode canon))))

;;; ------------------------------------------------------------
;;; Basic predicate
;;; ------------------------------------------------------------

(defun selection-active-p (editor)
  (editor-selection-active-p editor))

;;; ------------------------------------------------------------
;;; Start selection
;;; ------------------------------------------------------------

(defun start-selection (editor mode)
  (setf (editor-selection-active-p editor) t
        (editor-selection-mode editor) mode)

  (cond
    ;; linear
    ((eq mode :linear)
     (setf (editor-selection-start-x editor) (editor-cursor-x editor)
           (editor-selection-start-y editor) (editor-cursor-y editor)
           (editor-selection-end-x   editor) (editor-cursor-x editor)
           (editor-selection-end-y   editor) (editor-cursor-y editor)))

    ;; rectangular
    ((eq mode :rectangular)
     (if (editor-wrap-mode editor)
         (multiple-value-bind (vx vy)
             (logical->visual editor
                              (editor-cursor-y editor)
                              (editor-cursor-x editor))
           (setf (editor-selection-start-vx editor) vx
                 (editor-selection-start-vy editor) vy
                 (editor-selection-end-vx   editor) vx
                 (editor-selection-end-vy   editor) vy)
           (multiple-value-bind (lx ly)
               (visual->logical editor vy vx)
             (setf (editor-selection-start-x editor) lx
                   (editor-selection-start-y editor) ly
                   (editor-selection-end-x   editor) lx
                   (editor-selection-end-y   editor) ly)))
         (setf (editor-selection-start-x editor) (editor-cursor-x editor)
               (editor-selection-start-y editor) (editor-cursor-y editor)
               (editor-selection-end-x   editor) (editor-cursor-x editor)
               (editor-selection-end-y   editor) (editor-cursor-y editor))))

    ;; ladder rectangular
    ((eq mode :ladder-rectangular)
     (setf (editor-selection-start-x editor) (editor-cursor-x editor)
           (editor-selection-start-y editor) (editor-cursor-y editor)
           (editor-selection-end-x   editor) (editor-cursor-x editor)
           (editor-selection-end-y   editor) (editor-cursor-y editor)
           (editor-rect-end-x-per-row editor) nil)
     (push (cons (editor-cursor-y editor)
                 (editor-cursor-x editor))
           (editor-rect-end-x-per-row editor)))

    ;; visual rectangular
    ((eq mode :visual-rectangular)
     (multiple-value-bind (vx vy)
         (logical->visual editor
                          (editor-cursor-y editor)
                          (editor-cursor-x editor))
       (setf (editor-selection-start-vx editor) vx
             (editor-selection-start-vy editor) vy
             (editor-selection-end-vx   editor) vx
             (editor-selection-end-vy   editor) vy)))

    ;; vertical
    ((eq mode :vertical)
     (if (editor-wrap-mode editor)
         (multiple-value-bind (vx vy)
             (logical->visual editor
                              (editor-cursor-y editor)
                              (editor-vertical-col editor))
           (setf (editor-selection-start-vx editor) vx
                 (editor-selection-start-vy editor) vy
                 (editor-selection-end-vx   editor) vx
                 (editor-selection-end-vy   editor) vy))
         (let ((col (editor-vertical-col editor))
               (cy  (editor-cursor-y editor)))
           (setf (editor-selection-start-x editor) col
                 (editor-selection-start-y editor) cy
                 (editor-selection-end-x   editor) col
                 (editor-selection-end-y   editor) cy))))))

;;; ------------------------------------------------------------
;;; Update selection end
;;; ------------------------------------------------------------

(defun update-selection-end (editor)
  (case (editor-selection-mode editor)

    (:linear
     (setf (editor-selection-end-x editor) (editor-cursor-x editor)
           (editor-selection-end-y editor) (editor-cursor-y editor)))
       
    (:rectangular
     (if (editor-wrap-mode editor)
         (multiple-value-bind (vx vy)
             (logical->visual editor
                              (editor-cursor-y editor)
                              (editor-cursor-x editor))
           (let ((start-vy (editor-selection-start-vy editor)))
             (if (= vy start-vy)
                 (setf (editor-selection-end-vx editor)
                       (max (editor-selection-end-vx editor) vx))
                 (setf (editor-selection-end-vx editor) vx
                       (editor-selection-end-vy editor) vy))))
         (let ((cursor-x (editor-cursor-x editor))
               (cursor-y (editor-cursor-y editor)))
           (if (= cursor-y (editor-selection-end-y editor))
               (setf (editor-selection-end-x editor)
                     (max (editor-selection-end-x editor) cursor-x))
               (setf (editor-selection-end-y editor) cursor-y)))))

    (:ladder-rectangular
     (if (editor-wrap-mode editor)
         (multiple-value-bind (vx vy)
             (logical->visual editor
                              (editor-cursor-y editor)
                              (editor-cursor-x editor))
           (let* ((alist (editor-rect-end-x-per-row editor))
                  (entry (assoc vy alist)))
             (if (= vy (editor-selection-end-vy editor))
                 (progn
                   (if entry
                       (setf (cdr entry) vx)
                       (push (cons vy vx) (editor-rect-end-x-per-row editor)))
                   (setf (editor-selection-end-vx editor) vx))
                 (setf (editor-selection-end-vy editor) vy))))
         (let* ((cursor-x (editor-cursor-x editor))
                (cursor-y (editor-cursor-y editor))
                (alist    (editor-rect-end-x-per-row editor))
                (entry    (assoc cursor-y alist)))
           (if (= cursor-y (editor-selection-end-y editor))
               (progn
                 (if entry
                     (setf (cdr entry) cursor-x)
                     (push (cons cursor-y cursor-x)
                           (editor-rect-end-x-per-row editor)))
                 (setf (editor-selection-end-x editor) cursor-x))
               (setf (editor-selection-end-y editor) cursor-y)))))

    (:visual-rectangular
     (multiple-value-bind (vx vy)
         (logical->visual editor
                          (editor-cursor-y editor)
                          (editor-cursor-x editor))
       (setf (editor-selection-end-vx editor) vx
             (editor-selection-end-vy editor) vy)))

    (:vertical
     (if (editor-wrap-mode editor)
         (multiple-value-bind (vx vy)
             (logical->visual editor
                              (editor-cursor-y editor)
                              (editor-vertical-col editor))
           (setf (editor-selection-end-vx editor) vx
                 (editor-selection-end-vy editor) vy))
         (let ((col (editor-vertical-col editor))
               (cy  (editor-cursor-y editor)))
           (setf (editor-selection-end-x editor) col
                 (editor-selection-end-y editor) cy)))))
  ;; NEW: sync canonical-exclusive selection
  (sync-editor->canonical editor)
  (sync-canonical->editor editor)
  (sync-cursor-state editor :mode :logical))

;;; ------------------------------------------------------------
;;; Clear selection
;;; ------------------------------------------------------------

(defun clear-selection (editor)
  (setf (editor-selection-active-p editor) nil
        (editor-selection-start-x editor) 0
        (editor-selection-start-y editor) 0
        (editor-selection-end-x   editor) 0
        (editor-selection-end-y   editor) 0
        (editor-selection-start-vx editor) 0
        (editor-selection-start-vy editor) 0
        (editor-selection-end-vx   editor) 0
        (editor-selection-end-vy   editor) 0
        (editor-vertical-col editor) nil
        (editor-vertical-start-line editor) nil
        (editor-vertical-end-line editor) nil))

;;; ------------------------------------------------------------
;;; Logical selection bounds
;;; ------------------------------------------------------------

(defun selection-bounds-logical (editor)
  (case (editor-selection-mode editor)

    (:linear
     (let ((sx (editor-selection-start-x editor))
           (sy (editor-selection-start-y editor))
           (ex (editor-selection-end-x editor))
           (ey (editor-selection-end-y editor)))
       
       (values (min sy ey) (max sy ey)
               (min sx ex) (max sx ex))))

    (:rectangular
     (if (editor-wrap-mode editor)
         (multiple-value-bind (vy0 vy1 vx0 vx1)
             (selection-bounds-visual editor)
           (multiple-value-bind (lx0 ly0)
               (visual->logical editor vy0 vx0)
             (multiple-value-bind (lx1 ly1)
                 (visual->logical editor vy1 vx1)
               (values (min ly0 ly1)
                       (max ly0 ly1)
                       (min lx0 lx1)
                       (max lx0 lx1)))))
         (let ((sx (editor-selection-start-x editor))
               (sy (editor-selection-start-y editor))
               (ex (editor-selection-end-x editor))
               (ey (editor-selection-end-y editor)))
           (values (min sy ey) (max sy ey)
                   (min sx ex) (max sx ex)))))

    (:ladder-rectangular
     (let* ((start-x (editor-selection-start-x editor))
            (start-y (editor-selection-start-y editor))
            (end-y   (editor-selection-end-y editor))
            (alist   (editor-rect-end-x-per-row editor))
            (max-end-x
             (loop for y from (min start-y end-y) to (max start-y end-y)
                   maximize (or (cdr (assoc y alist)) start-x))))
       (values (min start-y end-y)
               (max start-y end-y)
               start-x
               max-end-x)))

    (:visual-rectangular
     (multiple-value-bind (vy0 vy1 vx0 vx1)
         (selection-bounds-visual editor)
       (multiple-value-bind (lx0 ly0)
           (visual->logical editor vy0 vx0)
         (multiple-value-bind (lx1 ly1)
             (visual->logical editor vy1 vx1)
           (values (min ly0 ly1)
                   (max ly0 ly1)
                   (min lx0 lx1)
                   (max lx0 lx1))))))

    (:vertical
     (multiple-value-bind (y0 y1 col)
         (selection-bounds-vertical editor)
       (values y0 y1 col col)))))

;;; ------------------------------------------------------------
;;; Visual selection bounds
;;; ------------------------------------------------------------

(defun selection-bounds-visual (editor)
  (let ((sx (editor-selection-start-vx editor))
        (sy (editor-selection-start-vy editor))
        (ex (editor-selection-end-vx editor))
        (ey (editor-selection-end-vy editor)))
    (values (min sy ey) (max sy ey)
            (min sx ex) (max sx ex))))

;;; ------------------------------------------------------------
;;; Vertical selection bounds
;;; ------------------------------------------------------------

(defun selection-bounds-vertical (editor)
  (if (editor-wrap-mode editor)
      (let ((vx0 (editor-selection-start-vx editor))
            (vy0 (editor-selection-start-vy editor))
            (vx1 (editor-selection-end-vx editor))
            (vy1 (editor-selection-end-vy editor)))
        (values (min vy0 vy1) (max vy0 vy1) vx0))
      (let ((col (editor-selection-start-x editor))
            (sy  (editor-selection-start-y editor))
            (ey  (editor-selection-end-y editor)))
        (values (min sy ey) (max sy ey) col))))

;;; ------------------------------------------------------------
;;; Extract logical selection text
;;; ------------------------------------------------------------

(defun extract-selection-text-logical (editor)
  (multiple-value-bind (y0 y1 x0 x1)
      (selection-bounds-logical editor)
    (let ((buf (editor-buffer editor)))
      (case (editor-selection-mode editor)

        (:linear
         (with-output-to-string (out)
           (loop for y from y0 to y1 do
             (let* ((line (buffer-line buf y))
                    (len  (length line))
                    (start (if (= y y0) (min x0 len) 0))
                    (end   (if (= y y1) (min x1 len) len)))
               (write-string (subseq line start end) out)
               (when (< y y1)
                 (write-char #\Newline out))))))

        (:rectangular
         (if (editor-wrap-mode editor)
             (extract-selection-text-rectangular editor)
             (loop for y from y0 to y1
                   collect
                   (let* ((line (buffer-line buf y))
                          (len  (length line)))
                     (subseq line (min x0 len)
                                  (min x1 len))))))

        (:ladder-rectangular
         (let ((alist (editor-rect-end-x-per-row editor)))
           (loop for y from y0 to y1
                 collect
                 (let* ((line (buffer-line buf y))
                        (len  (length line))
                        (entry (assoc y alist))
                        (end   (min (or (cdr entry) x0) len)))
                   (subseq line (min x0 len) end)))))

        (:vertical
         (extract-selection-text-vertical editor))))))

;;; ------------------------------------------------------------
;;; Linear selection ranges
;;; ------------------------------------------------------------

(defun linear-selection-ranges (editor)
  (let ((sx (editor-selection-start-x editor))
        (sy (editor-selection-start-y editor))
        (ex (editor-selection-end-x editor))
        (ey (editor-selection-end-y editor))
        (buf (editor-buffer editor)))
    (if (= sy ey)
        (list (list sy sx ex))
        (let ((ranges '()))
          (push (list sy sx ex) ranges)
          (loop for y from (1+ sy) below ey do
            (let* ((line (buffer-line buf y))
                   (len  (length line)))
              (push (list y 0 len) ranges)))
          (push (list ey 0 ex) ranges)
          (nreverse ranges)))))

;;; ------------------------------------------------------------
;;; Extract rectangular selection text (visual projection)
;;; ------------------------------------------------------------

(defun extract-selection-text-rectangular (editor)
  (multiple-value-bind (vy0 vy1 vx0 vx1)
      (selection-bounds-visual editor)
    (let* ((layout (editor-visual-lines editor))
           (rows   (visual-layout-rows layout))
           (frags  (visual-layout-fragments layout))
           (buf    (editor-buffer editor))
           (width  (- vx1 vx0))
           (result '()))
      (loop for vy from vy0 to vy1 do
        (let ((row-frags (gethash vy rows)))
          (if (and row-frags (> (length row-frags) 0))
              (let* ((frag-index (aref row-frags 0))
                     (frag       (aref frags frag-index)))
                (multiple-value-bind (lx ly)
                    (visual->logical editor vy vx0)
                  (let* ((line (buffer-line buf ly))
                         (len  (length line))
                         (start lx)
                         (end   (min (+ lx width) len)))
                    (push (subseq line start end) result))))
              (push "" result))))
      (coerce (nreverse result) 'vector))))

;;; ------------------------------------------------------------
;;; Extract visual selection text
;;; ------------------------------------------------------------

(defun extract-selection-text-visual (editor)
  (multiple-value-bind (vy0 vy1 vx0 vx1)
      (selection-bounds-visual editor)
    (let* ((layout (editor-visual-lines editor))
           (rows   (visual-layout-rows layout))
           (frags  (visual-layout-fragments layout))
           (result '()))
      (loop for vy from vy0 to vy1 do
            (let ((row-frags (gethash vy rows))
		  (line ""))
              (when row-frags
		(loop for frag-index across row-frags do
		      (let* ((frag (aref frags frag-index))
			     (segment (visual-fragment-segment frag))
			     (text (typecase segment
				     (text-segment (text-segment-text segment))
				     (math-segment (math-segment-ast segment))))
			     (frag-len (length text))
			     (local-start (max vx0 0))
			     (local-end   (min vx1 frag-len)))
			(when (< local-start local-end)
			  (setf line
				(concatenate 'string
					     line
					     (subseq text local-start local-end)))))))
              (push line result)))
      (coerce (nreverse result) 'vector))))

;;; ------------------------------------------------------------
;;; Extract vertical selection text
;;; ------------------------------------------------------------

(defun extract-selection-text-vertical (editor)
  "Return selected text for vertical selection as a list of single characters."
  (let ((buf (editor-buffer editor)))
    (if (editor-wrap-mode editor)
        ;; VISUAL vertical selection
        (multiple-value-bind (vy0 vy1 vx)
            (selection-bounds-vertical editor)
          (let ((result '()))
            (loop for vy from vy0 to vy1 do
              (multiple-value-bind (lx ly)
                  (visual->logical editor vy vx)
                (let* ((line (buffer-line buf ly))
                       (len  (length line))
                       (ch   (if (< lx len)
                                 (string (aref line lx))
                                 "")))
                  (push ch result))))
            (nreverse result)))

        ;; LOGICAL vertical selection
        (multiple-value-bind (y0 y1 col col2)
            (selection-bounds-logical editor)
          (declare (ignore col2))
          (let ((result '()))
            (loop for y from y0 to y1 do
              (let* ((line (buffer-line buf y))
                     (len  (length line))
                     (ch   (if (< col len)
                               (string (aref line col))
                               "")))
                (push ch result)))
            (nreverse result))))))

;;; ------------------------------------------------------------
;;; END OF FILE
;;; ------------------------------------------------------------
