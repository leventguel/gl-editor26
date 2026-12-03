(defpackage :gl-editor.languages.c-profile.syntax
  (:use :cl)
  (:export
   :*c-keywords*))

(in-package #:gl-editor.languages.c-profile.syntax)

(defparameter *c-keywords*
  '("int"
    "char"
    "void"
    "return"
    "if"
    "else"
    "while"
    "for"))
