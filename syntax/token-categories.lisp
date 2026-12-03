(defpackage :gl-editor.syntax.token-categories
  (:use :cl)
  (:export
   :*token-categories))

(in-package #:gl-editor.syntax.token-categories)

(defparameter *token-categories*
  '(:keyword
    :string
    :comment
    :function
    :type
    :variable
    :number
    :operator
    :punctuation
    :default))
