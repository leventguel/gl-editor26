(defpackage :gl-editor.ast.tokens
  (:use :cl)
  (:export
   :token
   :make-token
   :token-type
   "SETF TOKEN-TYPE"
   :token-text
   "SETF TOKEN-TEXT"
   :token-start
   "SETF TOKEN-START"
   :token-end
   "SETF TOKEN-END"))

(in-package #:gl-editor.ast.tokens)

(defstruct token
  type
  text
  start
  end)
