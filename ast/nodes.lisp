(defpackage :gl-editor.ast.nodes
  (:use :cl)
  (:export
   :ast-node
   :make-ast-node
   :ast-node-type
   "SETF AST-NODE-TYPE"
   :ast-node-start
   "SETF AST-NODE-START"
   :ast-node-end
   "SETF AST-NODE-END"
   :ast-node-children
   "SETF AST-NODE-CHILDREN"
   :ast-node-payload
   "SETF AST-NODE-PAYLOAD"
   :init-ast-node))

(in-package #:gl-editor.ast.nodes)

(defstruct ast-node
  type
  start
  end
  children
  payload)

(defun init-ast-node (&key start end children payload)
  (make-instance 'ast-node
                 :start start
                 :end end
                 :children children
		 :payload payload))
