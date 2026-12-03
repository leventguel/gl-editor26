(defpackage :gl-editor.core.transform
  (:use :cl)
  (:export
   :transform
   :make-transform
   :transform-m
   :make-identity-transform
   :translate
   :scale
   :compose
   :apply-transform))

(in-package :gl-editor.core.transform)

;;; ------------------------------------------------------------
;;; Hybrid transform system:
;;; - Struct-based transforms (for hierarchical math)
;;; - Simple apply-transform (for pixel rendering)
;;; ------------------------------------------------------------

(defstruct transform
  ;; 3×3 row-major matrix
  (m #(1.0 0.0 0.0
       0.0 1.0 0.0
       0.0 0.0 1.0)))

(defun make-identity-transform ()
  (make-transform))

;;; ------------------------------------------------------------
;;; Matrix modification (in-place transforms)
;;; ------------------------------------------------------------

(defun translate (tt dx dy)
  "Return a new transform translated by (dx, dy)."
  (let ((m (copy-seq (transform-m tt))))
    ;; translation is stored in m[2], m[5]
    (setf (aref m 2) (+ (aref m 2) dx)
          (aref m 5) (+ (aref m 5) dy))
    (make-transform :m m)))

(defun scale (tt sx sy)
  "Return a new transform scaled by (sx, sy)."
  (let ((m (copy-seq (transform-m tt))))
    ;; scale on diagonal
    (setf (aref m 0) (* (aref m 0) sx)
          (aref m 4) (* (aref m 4) sy))
    (make-transform :m m)))

;;; ------------------------------------------------------------
;;; Matrix × Matrix (hierarchical composition)
;;; ------------------------------------------------------------

(defun compose (a b)
  "Return A × B (row-major 3×3 matrix multiply)."
  (let* ((am (transform-m a))
         (bm (transform-m b))
         (r  (make-array 9)))
    (flet ((m (mat r c) (aref mat (+ (* r 3) c))))
      (dotimes (row 3)
        (dotimes (col 3)
          (setf (aref r (+ (* row 3) col))
                (+ (* (m am row 0) (m bm 0 col))
                   (* (m am row 1) (m bm 1 col))
                   (* (m am row 2) (m bm 2 col)))))))
    (make-transform :m r)))

;;; ------------------------------------------------------------
;;; Matrix × Point (pixel-space application)
;;; ------------------------------------------------------------

(defun apply-transform (tt x y)
  "Apply transform TT to pixel coordinates (x, y)."
  (let* ((m (transform-m tt))
         (a (aref m 0)) (b (aref m 1)) (c (aref m 2))
         (d (aref m 3)) (e (aref m 4)) (f (aref m 5)))
    (values (+ (* a x) (* b y) c)
            (+ (* d x) (* e y) f))))
