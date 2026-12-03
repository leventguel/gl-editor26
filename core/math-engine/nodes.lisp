(defpackage :gl-editor.core.math-engine.nodes
  (:use :cl)
  (:export
   :math-row
   :make-math-row
   :math-row-items
   :math-row-p
   :make-math-row-items

   :math-linebreak
   :make-math-linebreak
   :math-linebreak-p
   
   :math-ast
   :math-ast-node
   :math-ast-p
   :make-math-ast

   :math-glyph
   :make-math-glyph
   :math-glyph-char
   :math-glyph-p

   :math-sup
   :make-math-sup
   :math-sup-base
   :math-sup-script
   :math-sup-p

   :math-sub
   :make-math-sub
   :math-sub-base
   :math-sub-script
   :math-sub-p

   :math-frac
   :make-math-frac
   :math-frac-numerator
   :math-frac-denominator
   :math-frac-p

   :math-sqrt
   :make-math-sqrt
   :math-sqrt-inner
   :math-sqrt-p

   :math-op
   :make-math-op
   :math-op-char
   :math-op-p

   :mrow
   :mg
   :msup
   :msub
   :mfrac
   :msqrt
   :mop
   
   :math-children))

(in-package :gl-editor.core.math-engine.nodes)

(defstruct math-row items)

(defstruct math-linebreak)

;; AST definitions for math

(defstruct math-ast
  node)

(defstruct math-glyph
  char)

(defstruct math-sup
  base script)

(defstruct math-sub
  base script)

(defstruct math-frac
  numerator denominator)

(defstruct math-sqrt
  inner)

(defstruct math-op
  char)

;; constructors

(defun mrow (&rest items)
  (make-math-row :items items))

(defun mg (ch)
  (make-math-glyph :char ch))

(defun msup (base script)
  (make-math-sup :base base :script script))

(defun msub (base script)
  (make-math-sub :base base :script script))

(defun mfrac (num den)
  (make-math-frac :numerator num :denominator den))

(defun msqrt (inner)
  (make-math-sqrt :inner inner))

(defun mop (ch)
  (make-math-op :char ch))

(defun math-children (node)
  (cond
    ((math-ast-p node)
     (math-ast-node node))

    ((math-row-p node)
     (math-row-items node))

    ((math-linebreak-p node)
     nil)

    ((math-glyph-p node)
     nil)

    ((math-sup-p node)
     (list (math-sup-base node)
           (math-sup-script node)))

    ((math-sub-p node)
     (list (math-sub-base node)
           (math-sub-script node)))

    ((math-frac-p node)
     (list (math-frac-numerator node)
           (math-frac-denominator node)))

    ((math-sqrt-p node)
     (list (math-sqrt-inner node)))

    ((math-op-p node)
     nil)

    ((listp node)
     node)

    (t
     (error "Unknown math node type: ~A" node))))

