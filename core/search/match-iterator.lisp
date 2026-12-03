(defpackage :gl-editor.core.search.match-iterator
  (:use :cl)
  (:export
   :first-match
   :last-match
   :next-match-index
   :previous-match-index))

(in-package #:gl-editor.core.search.match-iterator)

(defun first-match (matches)
  (first matches))

(defun last-match (matches)
  (car (last matches)))

(defun next-match-index (matches index)
  (declare (ignore matches))
  (when index
    (1+ index)))

(defun previous-match-index (matches index)
  (declare (ignore matches))
  (when (and index (> index 0))
    (1- index)))
