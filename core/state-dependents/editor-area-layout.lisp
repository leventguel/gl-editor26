(defpackage :gl-editor.core.state-dependents.editor-area-layout
  (:use :cl
	:gl-editor.core.config
	:gl-editor.fonts.glyph-atlas
        :gl-editor.core.buffer.buffer-core
        :gl-editor.core.editor.editor-state
        :gl-editor.core.state-dependents.visual-lines)
  (:export
   ;; basic metrics
   :editor-total-rows
   :editor-viewport-rows
   :editor-max-scroll-y

   :editor-total-cols
   :editor-viewport-cols
   :editor-max-scroll-x

   ;; thumb ratios (for scrollbars)
   :editor-thumb-ratio-y
   :editor-thumb-ratio-x))

(in-package :gl-editor.core.state-dependents.editor-area-layout)

;;; ------------------------------------------------------------
;;; Vertical metrics (rows)
;;; ------------------------------------------------------------

(defun editor-total-rows (editor)
  "Return total number of visual rows for the buffer, independent of window viewport.
This uses the existing visual layout, which covers the entire buffer."
  (let* ((layout (editor-visual-lines editor)))
    (visual-layout-total-rows layout)))

(defun editor-viewport-rows (editor)
  "Return how many visual rows fit inside the editor viewport."
  (let* ((layout      (editor-visual-lines editor))
         ;;(line-height (visual-layout-default-line-height layout))
	 (line-height (round (glyph-atlas-line-height *atlas*)))
         (vp          (editor-viewport editor)))
    (floor (editor-viewport-height vp) line-height)))

(defun editor-max-scroll-y (editor)
  "Return maximum vertical scroll offset (0-based) for the editor area."
  (let* ((total-rows    (editor-total-rows editor))
         (viewport-rows (editor-viewport-rows editor)))
    (max 0 (- total-rows viewport-rows))))

(defun editor-thumb-ratio-y (editor)
  "Return vertical thumb ratio: visible rows / total rows."
  (let* ((total-rows    (editor-total-rows editor))
         (viewport-rows (editor-viewport-rows editor)))
    (if (> total-rows 0)
        (/ viewport-rows total-rows)
        1.0)))

;;; ------------------------------------------------------------
;;; Horizontal metrics (cols)
;;; ------------------------------------------------------------

(defun editor-total-cols (editor)
  "Return maximum logical line length in the buffer (for horizontal scrolling)."
  (let* ((buffer (editor-buffer editor)))
    (buffer-max-line-length buffer)))

(defun editor-viewport-cols (editor)
  "Return how many visual columns fit inside the editor viewport."
  (let* ((layout     (editor-visual-lines editor))
         (char-width (visual-layout-default-char-width layout))
         (vp         (editor-viewport editor)))
    (floor (editor-viewport-width vp) char-width)))

(defun editor-max-scroll-x (editor)
  "Return maximum horizontal scroll offset (0-based) for the editor area."
  (let* ((total-cols    (editor-total-cols editor))
         (viewport-cols (editor-viewport-cols editor)))
    (max 0 (- total-cols viewport-cols))))

(defun editor-thumb-ratio-x (editor)
  "Return horizontal thumb ratio: visible cols / total cols."
  (let* ((total-cols    (editor-total-cols editor))
         (viewport-cols (editor-viewport-cols editor)))
    (if (> total-cols 0)
        (/ viewport-cols total-cols)
        1.0)))
