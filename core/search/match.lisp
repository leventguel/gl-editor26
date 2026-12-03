(defpackage :gl-editor.core.search.match
  (:use :cl)
  (:export
   :match
   :make-match
   :match-start-offset
   "SETF MATCH-START-OFFSET"
   :match-end-offset
   "SETF MATCH-END-OFFSET"
   :match-line
   "SETF MATCH-LINE"
   :match-column
   "SETF MATCH-COLUMN"))

(in-package :gl-editor.core.search.match)

(defstruct match
  start-offset
  end-offset
  line
  column)
