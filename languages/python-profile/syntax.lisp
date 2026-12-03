(defpackage :gl-editor.languages.python-profile.syntax
  (:use :cl)
  (:export
   :*python-keywords*))

(in-package #:gl-editor.languages.python-profile.syntax)

(defparameter *python-keywords*
  '("def"
    "class"
    "if"
    "elif"
    "else"
    "for"
    "while"
    "return"))
