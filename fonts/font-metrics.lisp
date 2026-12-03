(defpackage :gl-editor.fonts.font-metrics
  (:use :cl :gl-editor.fonts.glyph-atlas)
  (:export
   :compute-basic-metrics
   :compute-italic-and-scripts
   :compute-bars-and-radicals
   :init-operator-size-table))

(in-package :gl-editor.fonts.font-metrics)

(defun compute-basic-metrics (atlas)
  (flet ((g (ch) (glyph-atlas-get-glyph atlas ch)))
    (let* ((gx (g #\x))
           (gH (g #\H))
           (g+ (g #\+)))
      (setf (glyph-atlas-x-height atlas)
            (if gx (glyph-h gx) (glyph-atlas-line-height atlas)))
      (setf (glyph-atlas-cap-height atlas)
            (if gH (glyph-h gH) (glyph-atlas-ascent atlas)))
      (setf (glyph-atlas-math-axis atlas)
            (if g+
                (+ (glyph-yoff g+) (/ (glyph-h g+) 2.0))
                (/ (glyph-atlas-line-height atlas) 2.0)))
      atlas)))

(defun compute-italic-and-scripts (atlas)
  (let ((table (make-hash-table)))
    ;; simplistic: mark a few known italic letters later when you add an italic font
    ;; for now, keep it empty but wired
    (setf (glyph-atlas-italic-correction atlas) table)

    ;; script shifts as fractions of ascent
    (let* ((asc (glyph-atlas-ascent atlas))
           (desc (glyph-atlas-descent atlas)))
      (setf (glyph-atlas-superscript-shift-up atlas) (* 0.6 asc))
      (setf (glyph-atlas-subscript-shift-down atlas) (* 0.3 (- desc))))
    atlas))

(defun compute-bars-and-radicals (atlas)
  (let* ((lh (glyph-atlas-line-height atlas)))
    (setf (glyph-atlas-fraction-bar-thickness atlas)
          (max 1 (round (* 0.08 lh))))
    (setf (glyph-atlas-radical-gap atlas)
          (round (* 0.15 lh)))
    atlas))

(defun init-operator-size-table (atlas)
  (setf (glyph-atlas-operator-size-table atlas)
        (make-hash-table))
  atlas)
