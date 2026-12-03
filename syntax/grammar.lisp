(defpackage :gl-editor.syntax.grammar
  (:use :cl)
  (:export
   :grammar
   :make-grammar
   :grammar-elems
   "SETF GRAMMAR-ELEMS"))

(in-package #:gl-editor.syntax.grammar)

(defstruct grammar
  elems)
