(defpackage :gl-editor.selection.selection-controller
  (:use :cl)
  (:import-from :gl-editor.core.geometry
                :logical-pos
                :logical-pos-line
                :logical-pos-col
                :visual-pos
                :visual-pos-row
                :visual-pos-col
                :selection-geometry
                :selection-geometry-mode-kind
                :selection-geometry-logical-start
                :selection-geometry-logical-end
                :selection-geometry-visual-start
                :selection-geometry-visual-end
                :selection-geometry-width
                :selection-geometry-height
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
                :editor-selection-active-p
                :editor-selection-mode
                :editor-wrap-mode
                :editor-buffer
                :editor-vertical-col
                :editor-vertical-start-line
                :editor-vertical-end-line
                :editor-vertical-prev-mode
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
                :editor-rect-end-x-per-row
                :editor-status-message
                :editor-canonical-selection)
  (:import-from :gl-editor.core.state-dependents.visual-lines
                :visual->logical
                :logical->visual)
  (:import-from :gl-editor.core.state-dependents.cursor-state
                :sync-cursor-state)
  (:import-from :gl-editor.selection.selection
                :sync-editor->canonical
                :sync-canonical->editor
                :start-selection
                :update-selection-end
                :clear-selection
                :selection-bounds-logical
                :selection-bounds-visual
                :selection-bounds-vertical
                :extract-selection-text-logical
                :extract-selection-text-visual
                :extract-selection-text-vertical
                :extract-selection-text-rectangular)
  (:import-from :gl-editor.selection.selection-geometry
                :extract-selection-geometry
                :delete-selection-logical)
  (:import-from :gl-editor.selection.selection-geometry-canonical
                :extract-selection-geometry-canonical
                :delete-selection-logical-canonical)
  (:export
   :begin-selection
   :extend-selection
   :collapse-selection
   :extract-selection
   :delete-selection
   :toggle-selection-mode
   :start-vertical-overlay
   :end-vertical-overlay))

(in-package :gl-editor.selection.selection-controller)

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
;; All *mutating* operations (delete-selection) use:
;;   - buffer-replace-line
;;   - buffer-insert-line
;;   - buffer-delete-line
;;
;; This hybrid approach is standard in rope-based editors and avoids
;; performance regressions while keeping correctness.

;;; ------------------------------------------------------------
;;; Begin selection
;;; ------------------------------------------------------------

(defun begin-selection (editor)
  (setf (editor-rect-end-x-per-row editor) nil)
  (setf (editor-selection-start-x editor) (editor-cursor-x editor)
        (editor-selection-start-y editor) (editor-cursor-y editor)
        (editor-selection-end-x   editor) (editor-cursor-x editor)
        (editor-selection-end-y   editor) (editor-cursor-y editor))
  (start-selection editor (editor-selection-mode editor))

  ;; NEW: sync canonical-exclusive selection
  (sync-editor->canonical editor)
  (sync-cursor-state editor :mode :logical))

;;; ------------------------------------------------------------
;;; Extend selection
;;; ------------------------------------------------------------

(defun extend-selection (editor old-x old-y)
  
  ;; Always update end first
  (update-selection-end editor)
  
  (if (editor-selection-active-p editor)
      
      ;; Already active → mode-specific extension
      (case (editor-selection-mode editor)
	
        (:vertical
         (if (editor-wrap-mode editor)
             (multiple-value-bind (vx vy)
                 (logical->visual editor
                                  (editor-cursor-y editor)
                                  (editor-vertical-col editor))
               ;; vertical visual end
               (setf (editor-selection-end-vx editor) (1+ vx)
                     (editor-selection-end-vy editor) vy))
             ;; vertical logical end
             (let ((col (editor-vertical-col editor))
                   (cy  (editor-cursor-y editor)))
               (setf (editor-selection-end-x editor) col
                     (editor-selection-end-y editor) cy)))))

      ;; First activation
      (case (editor-selection-mode editor)
	
        (:linear
	 
         (setf (editor-selection-active-p editor) t
               (editor-selection-start-x editor) old-x
               (editor-selection-start-y editor) old-y
               (editor-selection-end-x   editor) (editor-cursor-x editor)
               (editor-selection-end-y   editor) (editor-cursor-y editor))

         (update-selection-end editor))

        (:rectangular
         (if (editor-wrap-mode editor)
             ;; visual rectangular start
             (multiple-value-bind (vx vy)
                 (logical->visual editor old-y old-x)
               (setf (editor-selection-active-p editor) t
                     (editor-selection-start-vx editor) vx
                     (editor-selection-start-vy editor) vy
                     (editor-selection-end-vx   editor) vx
                     (editor-selection-end-vy   editor) vy))
             ;; logical rectangular start
             (setf (editor-selection-active-p editor) t
                   (editor-selection-start-x editor) old-x
                   (editor-selection-start-y editor) old-y
                   (editor-selection-end-x   editor) (editor-cursor-x editor)
                   (editor-selection-end-y   editor) (editor-cursor-y editor)))
         (update-selection-end editor))

        (:ladder-rectangular
         (setf (editor-selection-active-p editor) t
               (editor-selection-start-x editor) old-x
               (editor-selection-start-y editor) old-y
               (editor-selection-end-x   editor) (editor-cursor-x editor)
               (editor-selection-end-y   editor) (editor-cursor-y editor))
         (setf (editor-rect-end-x-per-row editor)
               (list (cons old-y old-x)))
         (update-selection-end editor))

        (:visual-rectangular
         (multiple-value-bind (vx vy)
             (logical->visual editor old-y old-x)
           (setf (editor-selection-active-p editor) t
                 (editor-selection-start-vx editor) vx
                 (editor-selection-start-vy editor) vy
                 (editor-selection-end-vx   editor) vx
                 (editor-selection-end-vy   editor) vy))
         (update-selection-end editor))

        (:vertical
         (if (editor-wrap-mode editor)
             (multiple-value-bind (vx vy)
                 (logical->visual editor
                                  old-y
                                  (editor-vertical-col editor))
               (setf (editor-selection-active-p editor) t
                     (editor-selection-start-vx editor) vx
                     (editor-selection-start-vy editor) vy
                     (editor-selection-end-vx   editor) vx
                     (editor-selection-end-vy   editor) vy))
             ;; logical vertical start
             (let ((col (editor-vertical-col editor))
                   (y0  (editor-vertical-start-line editor))
                   (cy  (editor-cursor-y editor)))
               (setf (editor-selection-active-p editor) t
                     (editor-selection-start-x editor) col
                     (editor-selection-start-y editor) y0
                     (editor-selection-end-x   editor) col
                     (editor-selection-end-y   editor) cy))))))
  
  ;; NEW: sync canonical-exclusive selection
  (sync-editor->canonical editor)
  (sync-cursor-state editor :mode :logical))

;;; ------------------------------------------------------------
;;; Collapse selection
;;; ------------------------------------------------------------

(defun collapse-selection (editor)
  (clear-selection editor)
  ;; NEW: sync canonical-exclusive selection
  (sync-editor->canonical editor)
  (sync-cursor-state editor :mode :logical))

;;; ------------------------------------------------------------
;;; Extract selection text
;;; ------------------------------------------------------------

(defun extract-selection (editor)
  (case (editor-selection-mode editor)
    (:linear
     (extract-selection-text-logical editor))

    (:rectangular
     (if (editor-wrap-mode editor)
         (extract-selection-text-rectangular editor)
         (extract-selection-text-logical editor)))

    (:ladder-rectangular
     (extract-selection-text-logical editor))

    (:visual-rectangular
     (extract-selection-text-visual editor))

    (:vertical
     (extract-selection-text-vertical editor))))

;;; ------------------------------------------------------------
;;; Delete selection
;;; ------------------------------------------------------------

(defun delete-selection (editor)
  (case (editor-selection-mode editor)

    ;; vertical deletion (special case)
    (:vertical
     (let* ((geom   (extract-selection-geometry-canonical editor))
            (ranges (selection-geometry-per-line-ranges geom))
            (buf    (editor-buffer editor)))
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
       (setf (editor-cursor-x editor)
             (logical-pos-col (selection-geometry-logical-start geom))
             (editor-cursor-y editor)
             (logical-pos-line (selection-geometry-logical-start geom)))
       (collapse-selection editor)))

    ;; all other modes use delete-selection-logical
    ((:linear :rectangular :ladder-rectangular :visual-rectangular)
     ;;(delete-selection-logical editor))))
     (delete-selection-logical-canonical editor))))

;;; ------------------------------------------------------------
;;; Toggle selection mode
;;; ------------------------------------------------------------

(defun toggle-selection-mode (editor)
  (let ((mode (editor-selection-mode editor)))

    ;; normalize logical coords if in visual mode
    (when (member mode '(:rectangular :visual-rectangular))
      (when (editor-wrap-mode editor)
        (multiple-value-bind (vy0 vy1 vx0 vx1)
            (selection-bounds-visual editor)
          (multiple-value-bind (lx0 ly0)
              (visual->logical editor vy0 vx0)
            (multiple-value-bind (lx1 ly1)
                (visual->logical editor vy1 vx1)
              (setf (editor-selection-start-x editor) lx0
                    (editor-selection-start-y editor) ly0
                    (editor-selection-end-x   editor) lx1
                    (editor-selection-end-y   editor) ly1))))))

    ;; rotate mode
    (setf (editor-selection-mode editor)
          (case mode
            (:linear             :rectangular)
            (:rectangular        :ladder-rectangular)
            (:ladder-rectangular :visual-rectangular)
            (:visual-rectangular :linear)))

    ;; recompute visual coords
    (let ((sx (editor-selection-start-x editor))
          (sy (editor-selection-start-y editor))
          (ex (editor-selection-end-x editor))
          (ey (editor-selection-end-y editor)))
      (multiple-value-bind (svx svy)
          (logical->visual editor sy sx)
        (setf (editor-selection-start-vx editor) svx
              (editor-selection-start-vy editor) svy))
      (multiple-value-bind (evx evy)
          (logical->visual editor ey ex)
        (setf (editor-selection-end-vx editor) evx
              (editor-selection-end-vy editor) evy))

      ;; initialize ladder widths
      (when (eq (editor-selection-mode editor) :ladder-rectangular)
        (let ((alist '()))
          (loop for y from (min sy ey) to (max sy ey) do
                (push (cons y ex) alist))
          (setf (editor-rect-end-x-per-row editor) alist)))

      ;; vertical mode cannot be toggled into
      (when (eq (editor-selection-mode editor) :vertical)
        (setf (editor-status-message editor)
              "forgot to turn off :vertical mode?")
        (setf (editor-selection-mode editor) :linear))))
  ;; NEW: sync canonical-exclusive selection
  (sync-editor->canonical editor)
  (sync-cursor-state editor :mode :logical))

;;; ------------------------------------------------------------
;;; Vertical overlay
;;; ------------------------------------------------------------

(defun start-vertical-overlay (editor)
  (let ((col (editor-cursor-x editor))
        (line (editor-cursor-y editor)))
    ;; store vertical geometry
    (setf (editor-vertical-col editor) col
          (editor-vertical-start-line editor) line
          (editor-vertical-end-line editor) line)

    ;; begin selection part
    (setf (editor-rect-end-x-per-row editor) nil)
    (setf (editor-selection-start-x editor) col
          (editor-selection-start-y editor) line
          (editor-selection-end-x   editor) col
          (editor-selection-end-y   editor) line)

    ;; activate vertical mode
    (start-selection editor :vertical))
  ;; NEW: sync canonical-exclusive selection
  (sync-editor->canonical editor)
  (sync-cursor-state editor :mode :logical))

(defun end-vertical-overlay (editor)
  (when (eq (editor-selection-mode editor) :vertical)
    (clear-selection editor)
    (setf (editor-selection-mode editor)
          (or (editor-vertical-prev-mode editor)
              :linear)))
  ;; NEW: sync canonical-exclusive selection
  (sync-editor->canonical editor)
  (sync-cursor-state editor :mode :logical))
