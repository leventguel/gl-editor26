(defpackage :gl-editor.ast.language-dispatch
  (:use :cl)
  (:export
   :*language-parsers*
   :register-language-parser
   :find-language-parser
   :parse-language))

(in-package #:gl-editor.ast.language-dispatch)

(defparameter *language-parsers*
  (make-hash-table :test #'equal))

(defun register-language-parser (language parser)
  (setf (gethash language *language-parsers*) parser))

(defun find-language-parser (language)
  (gethash language *language-parsers*))

(defun parse-language (language source)
  (let ((parser (find-language-parser language)))
    (when parser
      (funcall parser source))))
