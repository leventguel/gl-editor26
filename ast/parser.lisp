(defpackage :gl-editor.ast.parser
  (:use :cl
        :gl-editor.ast.nodes
        :gl-editor.ast.math-wrapper
        :gl-editor.ast.tokens
        :gl-editor.ast.lexer
        :gl-editor.ast.language-dispatch)
  (:import-from :gl-editor.core.math-engine.nodes
                :make-math-ast
                :math-ast-node
                :math-ast-p)
  (:import-from :gl-editor.core.math-engine.parser
                :parse-math)
  (:export :parse-editor-node))

(in-package :gl-editor.ast.parser)

(defun starts-with (prefix string)
  (and (>= (length string) (length prefix))
       (string= prefix (subseq string 0 (length prefix)))))

(defun parse-editor-node (string)
  (cond
    ((starts-with "@math{" string)
     (let ((end (position #\} string)))
       (if end
           (parse-math-wrapper string)
           string)))   ;; incomplete → plain text
    (t string)))
