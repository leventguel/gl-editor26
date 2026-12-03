(defpackage :gl-editor.core.nodes
  (:use :cl)
  (:export
   :node
   :node-type
   :node-x
   :node-y
   :node-width
   :node-height
   :node-children
   :make-node
   :make-line-node
   :make-text-node
   :make-math-node
   :make-ui-text-node
   :make-ui-modal-text-node
   :make-cursor-node))

(in-package :gl-editor.core.nodes)

(defstruct node
  type
  x
  y
  width
  height
  (children (make-array 0 :adjustable t :fill-pointer 0)))

(defun make-line-node (y height)
  (make-node :type :line
             :x 0
             :y y
             :width 0
             :height height
             :children (make-array 0 :adjustable t :fill-pointer 0)))

(defun make-text-node (x y width height text)
  (let ((n (make-node :type :text
                      :x x
                      :y y
                      :width width
                      :height height
                      :children (make-array 0 :adjustable t :fill-pointer 0))))
    (vector-push-extend text (node-children n))
    n))

(defun make-math-node (x y width height math-boxes)
  #|
  (format t "~&MAKE-MATH-NODE boxes=~A~%"
          (length math-boxes))
  |#
  (let ((n (make-node :type :math
                      :x x
                      :y y
                      :width width
                      :height height
                      :children (make-array 0 :adjustable t :fill-pointer 0))))
    ;; store math-boxes in children
    (dolist (box math-boxes)
      (vector-push-extend box (node-children n)))
    n))

(defun make-ui-text-node (x y width height ui-text)
  (let ((n (make-node :type :ui-text
                      :x x
                      :y y
                      :width width
                      :height height
                      :children (make-array 0 :adjustable t :fill-pointer 0))))
    (vector-push-extend ui-text (node-children n))
    n))

(defun make-ui-modal-text-node (x y width height ui-modal-text)
  (let ((n (make-node :type :ui-modal-text
                      :x x
                      :y y
                      :width width
                      :height height
                      :children (make-array 0 :adjustable t :fill-pointer 0))))
    (vector-push-extend ui-modal-text (node-children n))
    n))

(defun make-cursor-node (x y width height)
  (make-node :type :cursor
             :x x
             :y y
             :width width
             :height height
             :children (make-array 0 :adjustable t :fill-pointer 0)))
