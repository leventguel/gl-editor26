(defpackage :gl-editor.core.geometry
  (:use :cl)
  (:export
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
   :make-selection-geometry
   :normalize-logical-range
   :normalize-visual-range))

(in-package :gl-editor.core.geometry)

;;; ------------------------------------------------------------
;;; Basic coordinate structs
;;; ------------------------------------------------------------

(defstruct logical-pos
  line   ;; integer: logical line index
  col)   ;; integer: logical column index

(defstruct visual-pos
  row    ;; integer: visual row index
  col)   ;; integer: visual column index

;;; ------------------------------------------------------------
;;; Unified selection geometry
;;; ------------------------------------------------------------

(defstruct selection-geometry
  mode-kind               ;; :linear :rectangular :ladder-rectangular :visual-rectangular

  ;; logical coordinates
  logical-start           ;; logical-pos
  logical-end             ;; logical-pos

  ;; visual coordinates
  visual-start            ;; visual-pos
  visual-end              ;; visual-pos

  ;; geometry dimensions
  width                   ;; integer: visual width or logical width
  height                  ;; integer: number of rows

  ;; extracted text (mode-specific)
  logical-lines           ;; list of strings (rectangular or linear)
  visual-lines            ;; list of strings (visual rectangular)
  (per-line-ranges nil))  ;; list of (line start end)

;;; ------------------------------------------------------------
;;; Normalization helpers
;;; ------------------------------------------------------------

(defun normalize-logical-range (start end)
  "Return (values start end) with start <= end."
  (let ((s-line (logical-pos-line start))
        (s-col  (logical-pos-col  start))
        (e-line (logical-pos-line end))
        (e-col  (logical-pos-col  end)))
    (if (or (< e-line s-line)
            (and (= e-line s-line)
                 (< e-col s-col)))
        (values end start)
        (values start end))))

(defun normalize-visual-range (start end)
  "Return (values start end) with start <= end."
  (let ((s-row (visual-pos-row start))
        (s-col (visual-pos-col start))
        (e-row (visual-pos-row end))
        (e-col (visual-pos-col end)))
    (if (or (< e-row s-row)
            (and (= e-row s-row)
                 (< e-col s-col)))
        (values end start)
        (values start end))))
