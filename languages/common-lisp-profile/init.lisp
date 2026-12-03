(defpackage :gl-editor.languages.common-lisp-profile.init
  (:use :cl)
  (:export
   :*common-lisp-language*))

(in-package #:gl-editor.languages.common-lisp-profile.init)

(defparameter *common-lisp-language*
  :common-lisp)
