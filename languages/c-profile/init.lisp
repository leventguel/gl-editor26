(defpackage :gl-editor.languages.c-profile.init
  (:use :cl)
  (:export
   :*c-language*))

(in-package #:gl-editor.languages.c-profile.init)

(defparameter *c-language*
  :c)
