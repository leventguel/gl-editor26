(defpackage :gl-editor.selection.selection-geometry-canonical
  (:use :cl)
  (:import-from :split-sequence
                :split-sequence)
  (:import-from :gl-editor.core.geometry
                :logical-pos
                :logical-pos-line
                :logical-pos-col
                :visual-pos
                :visual-pos-row
                :visual-pos-col
                :selection-geometry-visual-start
                :selection-geometry-visual-end
                :selection-geometry-logical-lines
                :selection-geometry-visual-lines
                :selection-geometry-per-line-ranges
                :make-logical-pos
                :make-visual-pos
                :make-selection-geometry)
  (:import-from :gl-editor.core.buffer.buffer-core
                ;; IMPORTANT:
                ;; buffer-lines is intentionally kept for read-only geometry extraction.
                ;; See documentation remark below.
                :buffer-lines
                :buffer-line
                :buffer-line-count
                :buffer-replace-line
                :buffer-insert-line
                :buffer-delete-line)
  (:import-from :gl-editor.core.editor.editor-state
                :editor-selection-mode
                :editor-wrap-mode
                :editor-buffer
                :editor-cursor-x
                :editor-cursor-y
                :editor-vertical-col
                :editor-vertical-start-line
                :editor-vertical-end-line
                :editor-undo-stack
                :editor-redo-stack
                :snapshot-editor-state
                :editor-rect-end-x-per-row
                :editor-canonical-selection)
  (:import-from :gl-editor.core.state-dependents.visual-lines
                :logical->visual
                :visual->logical)
  (:import-from :gl-editor.core.state-dependents.cursor-state
                :sync-cursor-state)
  (:import-from :gl-editor.canonical.canonical
                :canonical-selection
                :canonical-selection-active-p
                :canonical-selection-logical-start
                :canonical-selection-logical-end)
  (:import-from :gl-editor.selection.selection
                :sync-editor->canonical
                :sync-canonical->editor
                :selection-active-p
                :clear-selection
                :selection-bounds-logical
                :selection-bounds-visual
                :selection-bounds-vertical
                :extract-selection-text-logical
                :extract-selection-text-visual
                :extract-selection-text-rectangular
                :linear-selection-ranges)
  (:export
   :extract-selection-geometry-canonical
   :%build-selection-geometry-logical
   :%build-selection-geometry-rectangular
   :%build-selection-geometry-visual
   :%build-selection-geometry-vertical
   :delete-selection-logical-canonical))

(in-package :gl-editor.selection.selection-geometry-canonical)

;;; ------------------------------------------------------------
;;; IMPORTANT ARCHITECTURAL REMARK
;;; ------------------------------------------------------------
;; This module intentionally uses `buffer-lines` for *read-only* geometry
;; extraction (rectangular, ladder, visual, vertical).
;;
;; Reason:
;;   - Rope-based buffers make `buffer-line` O(log n).
;;   - Geometry extraction often touches many lines repeatedly.
;;   - Using `buffer-lines` (a snapshot vector of strings) keeps geometry
;;     operations fast and does NOT mutate the buffer.
;;
;; All *mutating* operations (delete-selection-logical) use:
;;   - buffer-replace-line
;;   - buffer-insert-line
;;   - buffer-delete-line
;;
;; This hybrid approach is standard in rope-based editors and avoids
;; performance regressions while keeping correctness.

;;; ------------------------------------------------------------
;;; Extract selection geometry
;;; ------------------------------------------------------------

(defun extract-selection-geometry-canonical (editor)
  (case (editor-selection-mode editor)
    (:linear
     (%build-selection-geometry-logical editor))
    (:rectangular
     (if (editor-wrap-mode editor)
         (%build-selection-geometry-rectangular editor)
         (%build-selection-geometry-logical editor)))
    (:ladder-rectangular
     (%build-selection-geometry-logical editor))
    (:visual-rectangular
     (%build-selection-geometry-visual editor))
    (:vertical
     (%build-selection-geometry-vertical editor))))

;;; ------------------------------------------------------------
;;; Logical geometry (linear, rectangular, ladder-rectangular)
;;; ------------------------------------------------------------

(defun %build-selection-geometry-logical (editor)
  (multiple-value-bind (y0 y1 x0 x1)
      (selection-bounds-logical editor)
    (let* ((buf   (editor-buffer editor))
           (lines (buffer-lines buf))
           (mode  (editor-selection-mode editor))
           (logical-start (make-logical-pos :line y0 :col x0))
           (logical-end   (make-logical-pos :line y1 :col x1))
           vs-row vs-col ve-row ve-col)

      (multiple-value-setq (vs-col vs-row)
        (logical->visual editor y0 x0))
      (multiple-value-setq (ve-col ve-row)
        (logical->visual editor y1 x1))

      (let* ((visual-start (make-visual-pos :row vs-row :col vs-col))
             (visual-end   (make-visual-pos :row ve-row :col ve-col))
             (height       (max 1 (1+ (- y1 y0))))
             (width        (max 0 (- x1 x0)))
             logical-lines
             per-line-ranges)

        (ecase mode
          (:linear
           (let ((text (extract-selection-text-logical editor)))
             (setf logical-lines
                   (split-sequence #\Newline text))
             (setf per-line-ranges
                   (linear-selection-ranges editor))))

          (:rectangular
           (setf logical-lines
                 (loop for y from y0 to y1
                       collect
                       (let* ((line (aref lines y))
                              (len  (length line)))
                         (subseq line x0 (min x1 len)))))
           (setf per-line-ranges
                 (loop for y from y0 to y1
                       collect (list y x0 x1))))

          (:ladder-rectangular
           (setf logical-lines
                 (loop for y from y0 to y1
                       collect
                       (let* ((line  (aref lines y))
                              (len   (length line))
                              (alist (editor-rect-end-x-per-row editor))
                              (entry (assoc y alist))
                              (end-x (if entry (cdr entry) x1)))
                         (subseq line x0 (min end-x len)))))
           (setf per-line-ranges
                 (loop for y from y0 to y1
                       collect
                       (let* ((alist (editor-rect-end-x-per-row editor))
                              (entry (assoc y alist))
                              (end-x (if entry (cdr entry) x1)))
                         (list y x0 end-x))))))

        (make-selection-geometry
         :mode-kind mode
         :logical-start logical-start
         :logical-end   logical-end
         :visual-start  visual-start
         :visual-end    visual-end
         :width         width
         :height        height
         :logical-lines logical-lines
         :visual-lines  0
         :per-line-ranges per-line-ranges)))))

;;; ------------------------------------------------------------
;;; Rectangular geometry (wrap-mode ON)
;;; ------------------------------------------------------------

(defun %build-selection-geometry-rectangular (editor)
  (multiple-value-bind (vy0 vy1 vx0 vx1)
      (selection-bounds-visual editor)
    (let* ((visual-start (make-visual-pos :row vy0 :col vx0))
           (visual-end   (make-visual-pos :row vy1 :col vx1))
           ls-line ls-col le-line le-col)

      (multiple-value-setq (ls-col ls-line)
        (visual->logical editor vy0 vx0))
      (multiple-value-setq (le-col le-line)
        (visual->logical editor vy1 vx1))

      (let* ((logical-start (make-logical-pos :line ls-line :col ls-col))
             (logical-end   (make-logical-pos :line le-line :col le-col))
             (height        (max 1 (1+ (- vy1 vy0))))
             (width         (max 0 (- vx1 vx0)))
             (lines         (buffer-lines (editor-buffer editor)))
             logical-lines
             per-line-ranges)

        (setf logical-lines
              (loop for vy from vy0 to vy1
                    collect
                    (multiple-value-bind (lx ly)
                        (visual->logical editor vy vx0)
                      (let* ((line (aref lines ly))
                             (len  (length line))
                             (start lx)
                             (end   (+ lx width)))
                        (subseq line start (min end len))))))

        (setf per-line-ranges
              (loop for vy from vy0 to vy1
                    collect
                    (multiple-value-bind (lx ly)
                        (visual->logical editor vy vx0)
                      (list ly lx (+ lx width)))))

        (make-selection-geometry
         :mode-kind :rectangular
         :logical-start logical-start
         :logical-end   logical-end
         :visual-start  visual-start
         :visual-end    visual-end
         :width         width
         :height        height
         :logical-lines logical-lines
         :visual-lines 0
         :per-line-ranges per-line-ranges)))))

;;; ------------------------------------------------------------
;;; Visual rectangular geometry
;;; ------------------------------------------------------------

(defun %build-selection-geometry-visual (editor)
  (multiple-value-bind (vy0 vy1 vx0 vx1)
      (selection-bounds-visual editor)
    (let* ((visual-start (make-visual-pos :row vy0 :col vx0))
           (visual-end   (make-visual-pos :row vy1 :col vx1))
           ls-line ls-col le-line le-col)

      (multiple-value-setq (ls-col ls-line)
        (visual->logical editor vy0 vx0))
      (multiple-value-setq (le-col le-line)
        (visual->logical editor vy1 vx1))

      (let* ((logical-start (make-logical-pos :line ls-line :col ls-col))
             (logical-end   (make-logical-pos :line le-line :col le-col))
             (height        (max 1 (1+ (- vy1 vy0))))
             (width         (max 0 (1+ (- vx1 vx0))))
             (rows          (extract-selection-text-visual editor))
             (visual-lines  (coerce rows 'list))
             per-line-ranges)

        (setf per-line-ranges
              (loop for vy from vy0 to vy1
                    collect
                    (multiple-value-bind (lx ly)
                        (visual->logical editor vy vx0)
                      (list ly lx (+ lx width)))))

        (make-selection-geometry
         :mode-kind :visual-rectangular
         :logical-start logical-start
         :logical-end   logical-end
         :visual-start  visual-start
         :visual-end    visual-end
         :width         width
         :height        height
         :logical-lines 0
         :visual-lines  visual-lines
         :per-line-ranges per-line-ranges)))))

;;; ------------------------------------------------------------
;;; Vertical geometry
;;; ------------------------------------------------------------

(defun %build-selection-geometry-vertical (editor)
  (if (editor-wrap-mode editor)
      ;; VISUAL vertical geometry
      (multiple-value-bind (vy0 vy1 vx)
          (selection-bounds-vertical editor)
        (let ((lines (buffer-lines (editor-buffer editor)))
              (logical-lines '())
              (per-line-ranges '()))
          (loop for vy from vy0 to vy1 do
            (multiple-value-bind (lx ly)
                (visual->logical editor vy vx)
              (let* ((line (aref lines ly))
                     (len  (length line))
                     (end  (min (1+ lx) len)))
                (push (if (< lx len)
                          (string (aref line lx))
                          "")
                      logical-lines)
                (push (list ly lx end) per-line-ranges))))
          (let* ((ranges (nreverse per-line-ranges))
                 (first-range (first ranges))
                 (last-range  (car (last ranges))))
            (make-selection-geometry
             :mode-kind :vertical
             :logical-start (make-logical-pos :line (second first-range)
                                              :col  (first first-range))
             :logical-end   (make-logical-pos :line (second last-range)
                                              :col  (first last-range))
             :visual-start  (make-visual-pos :row vy0 :col vx)
             :visual-end    (make-visual-pos :row vy1 :col vx)
             :width 1
             :height (1+ (- vy1 vy0))
             :logical-lines (nreverse logical-lines)
             :visual-lines 0
             :per-line-ranges ranges))))

      ;; LOGICAL vertical geometry
      (let* ((col (editor-vertical-col editor))
             (y0  (editor-vertical-start-line editor))
             (y1  (editor-vertical-end-line editor)))
        (when (or (null col) (null y0) (null y1))
          (return-from %build-selection-geometry-vertical
            (make-selection-geometry
             :mode-kind :vertical
             :logical-start (make-logical-pos :line 0 :col 0)
             :logical-end   (make-logical-pos :line 0 :col 0)
             :visual-start  (make-visual-pos :row y0 :col 0)
             :visual-end    (make-visual-pos :row y1 :col 0)
             :width 0
             :height 0
             :logical-lines '()
             :visual-lines 0
             :per-line-ranges '())))

        (let* ((lines (buffer-lines (editor-buffer editor)))
               (logical-lines
                (loop for y from y0 to y1
                      collect (let* ((line (aref lines y))
                                     (len  (length line)))
                                (if (< col len)
                                    (string (aref line col))
                                    ""))))
               (per-line-ranges
                (loop for y from y0 to y1
                      collect (list y col (1+ col)))))

          (make-selection-geometry
           :mode-kind :vertical
           :logical-start (make-logical-pos :line y0 :col col)
           :logical-end   (make-logical-pos :line y1 :col col)
           :visual-start  (make-visual-pos :row y0 :col 0)
           :visual-end    (make-visual-pos :row y1 :col 0)
           :width 1
           :height (1+ (- y1 y0))
           :logical-lines logical-lines
           :visual-lines 0
           :per-line-ranges per-line-ranges)))))

;;; ------------------------------------------------------------
;;; Delete selection (all modes except vertical handled here)
;;; ------------------------------------------------------------

(defun delete-selection-logical-canonical (editor)
  (snapshot-editor-state editor)
  (let* ((mode  (editor-selection-mode editor))
         (buf   (editor-buffer editor)))

    ;; vertical handled separately
    (when (eq mode :vertical)
      (let ((col (editor-vertical-col editor))
            (y0  (editor-vertical-start-line editor))
            (y1  (editor-vertical-end-line editor)))
        (loop for y from y0 to y1 do
          (let* ((line (buffer-line buf y))
                 (len  (length line)))
            (when (< col len)
              (buffer-replace-line buf y
                (concatenate 'string
                             (subseq line 0 col)
                             (subseq line (1+ col)))))))
        (setf (editor-cursor-y editor) y0
              (editor-cursor-x editor) col)
        (clear-selection editor)
        (return-from delete-selection-logical-canonical nil)))

    ;; linear deletion
    (when (eq mode :linear)
      (let* ((canon (editor-canonical-selection editor))
             (start (canonical-selection-logical-start canon))
             (end   (canonical-selection-logical-end canon))
             (y0 (car start))
             (x0 (cdr start))
             (y1 (car end))
             (x1 (cdr end)))
        (cond
          ((= y0 y1)
           (let* ((line (buffer-line buf y0))
                  (len  (length line))
                  (s    (min x0 len))
                  (e    (min x1 len)))
             (buffer-replace-line buf y0
               (concatenate 'string
                            (subseq line 0 s)
                            (subseq line e)))
             (setf (editor-cursor-y editor) y0
                   (editor-cursor-x editor) s)))

          (t
           (let* ((first-line (buffer-line buf y0))
                  (last-line  (buffer-line buf y1))
                  (first-len  (length first-line))
                  (last-len   (length last-line))
                  (s0         (min x0 first-len))
                  (s1         (min x1 last-len))
                  (new-first  (subseq first-line 0 s0))
                  (new-last   (subseq last-line s1)))
             ;; delete middle lines
             (loop for y from (1+ y0) below y1 do
               (buffer-delete-line buf y0)) ;; always delete at y0

             ;; replace first + last
             (buffer-replace-line buf y0 new-first)
             (buffer-replace-line buf (1+ y0) new-last)

             (setf (editor-cursor-y editor) y0
                   (editor-cursor-x editor) 0))))

      (clear-selection editor)
      (sync-canonical->editor editor)
      (sync-cursor-state editor :mode :logical)

      (return-from delete-selection-logical-canonical nil)))

    ;; rectangular / ladder / visual rectangular deletion
    (when (member mode '(:rectangular :ladder-rectangular :visual-rectangular))
      (let* ((geom   (extract-selection-geometry-canonical editor))
             (ranges (selection-geometry-per-line-ranges geom)))
        (dolist (range ranges)
          (destructuring-bind (line start end) range
            (let* ((old (buffer-line buf line))
                   (len (length old))
                   (s   (min start len))
                   (e   (min end   len)))
              (buffer-replace-line buf line
                (concatenate 'string
                             (subseq old 0 s)
                             (subseq old e))))))
        (let* ((first-range (first ranges))
               (line (first first-range))
               (col  (second first-range)))
          (setf (editor-cursor-y editor) line
                (editor-cursor-x editor) col))
        (clear-selection editor)
        (return-from delete-selection-logical-canonical nil)))))
