(defpackage :gl-editor.ops.block-ops
  (:use :cl)
  (:import-from :gl-editor.core.geometry
                :logical-pos
                :logical-pos-line
                :logical-pos-col
                :make-logical-pos
                :visual-pos
                :visual-pos-row
                :visual-pos-col
                :make-visual-pos
                :selection-geometry
                :make-selection-geometry
                :selection-geometry-logical-start
                :selection-geometry-logical-end
                :selection-geometry-visual-start
                :selection-geometry-visual-end
                :selection-geometry-logical-lines
                :selection-geometry-visual-lines
                :selection-geometry-width
                :selection-geometry-height)
  (:import-from :gl-editor.core.buffer.buffer-core
                ;; IMPORTANT:
                ;; buffer-lines is intentionally kept for read-only geometry extraction.
                ;; All mutations use buffer-line / buffer-replace-line.
                :buffer-lines
                :buffer-line
                :buffer-line-count
                :buffer-replace-line
                :buffer-insert-line)
  (:import-from :gl-editor.core.editor.editor-state
                :editor-buffer)
  (:import-from :gl-editor.canonical-helpers.logical-geometry-helpers
                :extract-current-geometry)
  (:export
   :transpose-block
   :rotate-block-90
   :column-insert
   :fill-rectangle
   :make-geometry-from-block))

(in-package :gl-editor.ops.block-ops)

;;; ------------------------------------------------------------
;;; IMPORTANT ARCHITECTURAL REMARK
;;; ------------------------------------------------------------
;; This module keeps `buffer-lines` for read-only extraction of text blocks.
;; All buffer mutations (column-insert, fill-rectangle) use:
;;   - buffer-line
;;   - buffer-replace-line
;;   - buffer-insert-line
;; This ensures rope backend correctness and performance.

;;; ------------------------------------------------------------
;;; Transpose block
;;; ------------------------------------------------------------

(defun transpose-block (block)
  (let* ((rows   (coerce block 'vector))
         (height (length rows))
         (width  (length (aref rows 0)))
         (result (make-array 0 :adjustable t :fill-pointer 0)))
    (loop for col from 0 below width do
      (let ((col-chars (make-array 0 :adjustable t :fill-pointer 0)))
        (loop for row from 0 below height do
          (vector-push-extend (aref (aref rows row) col) col-chars))
        (vector-push-extend (coerce col-chars 'string) result)))
    result))

;;; ------------------------------------------------------------
;;; Rotate block 90° clockwise
;;; ------------------------------------------------------------

(defun rotate-block-90 (block)
  (let* ((rows (coerce block 'vector))
         (height (length rows))
         (width (length (aref rows 0)))
         (result (make-array 0 :adjustable t :fill-pointer 0)))
    (loop for col from 0 below width do
      (let ((col-chars (make-array 0 :adjustable t :fill-pointer 0)))
        (loop for row from (1- height) downto 0 do
          (vector-push-extend (aref (aref rows row) col) col-chars))
        (vector-push-extend (coerce col-chars 'string) result)))
    result))

;;; ------------------------------------------------------------
;;; Column insert (rope‑safe)
;;; ------------------------------------------------------------

(defun column-insert (editor ch)
  (let* ((geom (extract-current-geometry editor))
         (start (logical-pos-col (selection-geometry-logical-start geom)))
         (end   (logical-pos-col (selection-geometry-logical-end geom)))
         (buf   (editor-buffer editor)))
    (loop for row from (logical-pos-line (selection-geometry-logical-start geom))
          to   (logical-pos-line (selection-geometry-logical-end geom))
          do
          (let* ((line (buffer-line buf row))
                 (len  (length line)))
            ;; grow line horizontally if needed
            (when (< len start)
              (setf line (concatenate 'string
                                      line
                                      (make-string (- start len)
                                                   :initial-element #\Space))))
            ;; insert character
            (buffer-replace-line buf row
              (concatenate 'string
                           (subseq line 0 start)
                           (string ch)
                           (subseq line start)))))))

;;; ------------------------------------------------------------
;;; Fill rectangle (rope‑safe)
;;; ------------------------------------------------------------

(defun fill-rectangle (editor ch)
  (let* ((geom (extract-current-geometry editor))
         (start-col (logical-pos-col (selection-geometry-logical-start geom)))
         (end-col   (logical-pos-col (selection-geometry-logical-end geom)))
         (start-row (logical-pos-line (selection-geometry-logical-start geom)))
         (end-row   (logical-pos-line (selection-geometry-logical-end geom)))
         (buf       (editor-buffer editor)))
    (loop for row from start-row to end-row do
      (let* ((line (buffer-line buf row))
             (len  (length line)))
        ;; grow line horizontally if needed
        (when (< len end-col)
          (setf line (concatenate 'string
                                  line
                                  (make-string (- end-col len)
                                               :initial-element #\Space))))
        ;; fill rectangle
        (buffer-replace-line buf row
          (concatenate 'string
                       (subseq line 0 start-col)
                       (make-string (- end-col start-col)
                                    :initial-element ch)
                       (subseq line end-col)))))))

;;; ------------------------------------------------------------
;;; Make geometry from block (for transpose)
;;; ------------------------------------------------------------

(defun make-geometry-from-block (block)
  (let* ((height (length block))
         (width  (length (first block))))
    (make-selection-geometry
     :mode-kind :rectangular
     :logical-start (make-logical-pos :line 0 :col 0)
     :logical-end   (make-logical-pos :line (1- height) :col width)
     :visual-start  (make-visual-pos :row 0 :col 0)
     :visual-end    (make-visual-pos :row (1- height) :col width)
     :width width
     :height height
     :logical-lines block
     :visual-lines nil)))
