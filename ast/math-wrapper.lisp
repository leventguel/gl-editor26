(defpackage :gl-editor.ast.math-wrapper
  (:use :cl
        :gl-editor.core.math-engine.nodes
        :gl-editor.core.math-engine.parser)
  (:export :parse-math-wrapper))

(in-package :gl-editor.ast.math-wrapper)

(defun extract-brace-content (string)
  (let* ((start (position #\{ string))
         (end   (position #\} string :from-end t)))
    (unless (and start end (> end start))
      (error "Malformed @math{} block"))
    (subseq string (1+ start) end)))

#+(or)
(defun parse-math-wrapper (string)
  (let ((content (extract-brace-content string)))
    (make-math-ast :node (parse-math content))))

(defun parse-math-wrapper (string)
  (let ((content (extract-brace-content string)))
    (cond
      ;; empty or missing content → treat as empty math
      ((or (null content)
           (string= content ""))
       (make-math-ast :node (mrow)))  ;; or :node nil if you prefer

      ;; normal case → parse math expression
      (t
       (make-math-ast :node (parse-math content))))))
