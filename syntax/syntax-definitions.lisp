(defpackage :gl-editor.syntax.syntax-definitions
  (:use :cl)
  (:export
   :syntax-definition
   :make-syntax-definition
   :syntax-definition-name
   "SETF SYNTAX-DEFINITION-NAME"
   :syntax-definition-keywords
   "SETF SYNTAX-DEFINITION-KEYWORDS"
   :syntax-definition-comment-start
   "SETF SYNTAX-DEFINITION-COMMENT-START"
   :syntax-definition-commend-end
   "SETF SYNTAX-DEFINITION-COMMENT-END"
   :syntax-definition-string-delimiters
   "SETF SYNTAX-DEFINITION-STRING-DELIMITERS"))
  
(in-package #:gl-editor.syntax.syntax-definitions)

(defstruct syntax-definition
  name
  keywords
  comment-start
  comment-end
  string-delimiters)
