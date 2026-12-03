(defpackage :gl-editor.languages.common-lisp-profile.syntax
  (:use :cl)
  (:export
   :*common-lisp-keywords*))

(in-package #:gl-editor.languages.common-lisp-profile.syntax)

(defparameter *common-lisp-keywords*
  '("defun"
    "defclass"
    "defmethod"
    "defparameter"
    "lambda"
    "let"
    "if"
    "cond"))
