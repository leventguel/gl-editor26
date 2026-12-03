(defpackage :gl-editor.clipboard.replay
  (:use :cl)
  (:import-from :gl-editor.core.geometry
		:selection-geometry-logical-lines
		:selection-geometry-per-line-ranges)
  (:import-from :gl-editor.core.buffer.buffer-core
		:buffer-line
		:buffer-line-count
		:buffer-replace-line
		:buffer-insert-line)
  (:import-from :gl-editor.core.editor.editor-state
		:editor-selection-active-p
		:editor-buffer
		:editor-cursor-mode
		:editor-cursor-geom
		:editor-cursor-mutation
		:editor-cursor-x
		:editor-cursor-y
		:editor-paste-ring
		:editor-paste-ring-index
		:editor-vertical-col
		:editor-vertical-start-line
		:editor-vertical-end-line
		:editor-global-mode
		:insert-char-at
		:replace-char-at
		:editor-canonical-selection)
  (:import-from :gl-editor.core.state-dependents.visual-lines
		:logical->visual
		:visual->logical)
  (:import-from :gl-editor.core.state-dependents.cursor-state
		:sync-cursor-state)
  (:import-from :gl-editor.core.state-dependents.patch-pasting
		:paste-patch
		:paste-patch-mode
		:paste-patch-geometry
		:paste-patch-text-data
		:paste-patch-inverse-text-data
		:record-paste-patch)
  (:import-from :gl-editor.canonical.canonical
		:canonical-selection
		:canonical-selection-active-p
		:canonical-selection-logical-start
		:canonical-selection-logical-end)
  (:import-from :gl-editor.selection.selection
		:sync-editor->canonical
		:sync-canonical->editor
		:selection-active-p)
  (:import-from :gl-editor.canonical-helpers.canonical-helpers
		:%set-logical-cursor-canonical)
  (:import-from :gl-editor.clipboard.clipboard
		:apply-vertical-parallel
		:paste-from-geometry)
  (:export
   :replay-rectangular
   :replay-linear
   :replay-vertical
   :replay-visual-rectangular
   :replay-vertical-parallel
   :replay-cut))

(in-package :gl-editor.clipboard.replay)

;;; ------------------------------------------------------------
;;; RECTANGULAR REPLAY (always insert at current cursor)
;;; ------------------------------------------------------------

(defun apply-rectangular (editor text-lines)
  (let* ((cx (editor-cursor-x editor))
	 (cy (editor-cursor-y editor))
	 (buf (editor-buffer editor)))
    (loop for i from 0 below (length text-lines) do
	  (let* ((y (+ cy i)) (text (nth i text-lines)))
	    ;; grow buffer
	    (loop while (>= y (buffer-line-count buf)) do
		  (buffer-insert-line buf (buffer-line-count buf) ""))
	    (let* ((line (buffer-line buf y))
		   (len (length line)))
	      (when (< len cx)
		(setf line (concatenate 'string line (make-string (- cx len) :initial-element #\Space))))
	      (buffer-replace-line buf y (concatenate 'string (subseq line 0 cx) text (subseq line cx))))))))

(defun replay-rectangular (editor patch)
  (apply-rectangular editor (paste-patch-text-data patch))
  (sync-editor->canonical editor)
  (sync-canonical->editor editor)
  (sync-cursor-state editor :mode :logical))

;;; ------------------------------------------------------------
;;; LINEAR REPLAY (insert block at current cursor, like paste-linear-geom)
;;; ------------------------------------------------------------

(defun apply-linear (editor text-lines)
  (let* ((buf (editor-buffer editor))
	 (cy (editor-cursor-y editor))
	 (cx (editor-cursor-x editor)))
    ;; first line: before + first + after
    (let* ((line (buffer-line buf cy))
	   (before (subseq line 0 cx))
	   (after (subseq line cx)))
      (buffer-replace-line buf cy (concatenate 'string before (first text-lines) after)))
    ;; middle lines: insert whole lines
    (loop for l in (rest text-lines) for y from (1+ cy) do (buffer-insert-line buf y l))
    ;; cursor update
    (setf (editor-cursor-y editor) (+ cy (length text-lines) -1)
	  (editor-cursor-x editor) (length (car (last text-lines))))))

(defun replay-linear (editor patch)
  (apply-linear editor (paste-patch-text-data patch))
  (setf (editor-cursor-mode editor) :linear
	(editor-cursor-geom editor) :horizontal
	(editor-cursor-mutation editor) :paste-linear
	(editor-selection-active-p editor) nil
	(editor-vertical-col editor) nil
	(editor-vertical-start-line editor) nil
	(editor-vertical-end-line editor) nil)
  (sync-editor->canonical editor)
  (sync-canonical->editor editor)
  (sync-cursor-state editor :mode :logical))

;;; ------------------------------------------------------------
;;; VERTICAL REPLAY (respect insert/replace mode, use current cursor)
;;; ------------------------------------------------------------

(defun apply-vertical (editor text-lines)
  (let* ((cx (editor-cursor-x editor))
	 (cy0 (editor-cursor-y editor))
	 (buf (editor-buffer editor))
	 (cy cy0))
    (loop for row in text-lines do
	  (let ((ch (aref row 0)))
	    (loop while (>= cy (buffer-line-count buf)) do
		  (buffer-insert-line buf (buffer-line-count buf) ""))
	    (if (editor-global-mode editor)
		(insert-char-at editor ch cx cy)
		(replace-char-at editor ch cx cy))
	    (incf cy)))))

(defun replay-vertical (editor patch)
  (apply-vertical editor (paste-patch-text-data patch))
  (sync-editor->canonical editor)
  (sync-canonical->editor editor)
  (sync-cursor-state editor :mode :logical))

;;; ------------------------------------------------------------
;;; VISUAL-RECTANGULAR REPLAY (VR-A1)
;;; ------------------------------------------------------------

(defun apply-visual-rectangular (editor rows)
  (let* ((buf (editor-buffer editor))
	 (cy (editor-cursor-y editor))
	 (cx (editor-cursor-x editor)))
    (multiple-value-bind (cursor-vy cursor-vx)
	(logical->visual editor cy cx)
      (multiple-value-bind (check-lx check-ly)
	  (visual->logical editor cursor-vy cursor-vx)
	(if (/= check-ly cy)
	    ;; fallback: visual layer can’t represent this line yet → rectangular
	    (apply-rectangular editor rows)
	    (progn
	      (loop for i from 0 below (length rows) do
		    (let* ((row-text (nth i rows))
			   (target-vy (+ cursor-vy i)))
		      (multiple-value-bind (lx ly)
			  (visual->logical editor target-vy cursor-vx)
			;; grow buffer vertically
			(loop while (>= ly (buffer-line-count buf)) do
			      (buffer-insert-line buf (buffer-line-count buf) ""))
			(let* ((line (buffer-line buf ly))
			       (len (length line)))
			  (when (< len lx)
			    (setf line (concatenate 'string line (make-string (- lx len) :initial-element #\Space))))
			  (buffer-replace-line buf ly (concatenate 'string (subseq line 0 lx) row-text (subseq line lx)))))))
	      ;; cursor update via visual→logical
	      (multiple-value-bind (end-lx end-ly)
		  (visual->logical editor cursor-vy (+ cursor-vx (length (first rows))))
		(loop while (>= end-ly (buffer-line-count buf)) do
		      (buffer-insert-line buf (buffer-line-count buf) ""))
		(setf (editor-cursor-x editor) end-lx (editor-cursor-y editor) end-ly)))))))
  (sync-editor->canonical editor)
  (sync-canonical->editor editor)
  (sync-cursor-state editor :mode :logical))

(defun replay-visual-rectangular (editor patch)
  ;; patch geometry is a selection-geometry
  ;; let paste-from-geometry derive the mode from it.
  (paste-from-geometry editor (paste-patch-geometry patch) (paste-patch-text-data patch))
  (sync-editor->canonical editor)
  (sync-canonical->editor editor)
  (sync-cursor-state editor :mode :logical))

;;; ------------------------------------------------------------
;;; VERTICAL-PARALLEL REPLAY
;;; ------------------------------------------------------------

(defun replay-vertical-parallel (editor patch)
  (apply-vertical-parallel editor (paste-patch-text-data patch))
  (sync-editor->canonical editor)
  (sync-canonical->editor editor)
  (sync-cursor-state editor :mode :logical))

;;; ------------------------------------------------------------
;;; CUT REPLAY (just reinsert cut text as linear block at cursor)
;;; ------------------------------------------------------------

(defun replay-cut (editor patch)
  (apply-linear editor (paste-patch-text-data patch))
  (sync-editor->canonical editor)
  (sync-canonical->editor editor)
  (sync-cursor-state editor :mode :logical))
