(defpackage :gl-editor.core.math-engine.caret-sites
  (:use :cl)

  (:export

   ;; math caret
   #:math-caret
   #:make-math-caret
   #:math-caret-node
   #:math-caret-kind
   #:math-caret-offset
   #:math-caret-source-position
   #:math-caret-pixel-x
   #:math-caret-pixel-y
   #:math-caret-boundary
   
   ;; math caret site
   #:math-caret-site
   #:make-math-caret-site
   #:math-caret-site-offset
   #:math-caret-site-pixel-x
   #:math-caret-site-pixel-y
   #:math-caret-site-region
   #:math-caret-site-left
   #:math-caret-site-right
   #:math-caret-site-up
   #:math-caret-site-down
   
   #:translate-caret-sites
   #:offset-caret-sites

   ))

(in-package :gl-editor.core.math-engine.caret-sites)

(defstruct math-caret
  node

  kind

  ;; canonical edit position
  offset

  ;; belongs to coord system
  source-position
  
  ;; current rendered position
  pixel-x
  pixel-y
  boundary)

(defstruct math-caret-site
  offset
  
  pixel-x
  pixel-y

  region

  left
  right
  up
  down)

(defun translate-caret-sites (sites dx dy region)
  (mapcar
   (lambda (site)
     (make-math-caret-site
      :offset (math-caret-site-offset site)
      :pixel-x (+ (math-caret-site-pixel-x site) dx)
      :pixel-y (+ (math-caret-site-pixel-y site) dy)
      :region region))
   sites))

(defun offset-caret-sites (sites offset)
  (mapcar
   (lambda (site)
     (make-math-caret-site
      :offset (+ offset
                 (math-caret-site-offset site))
      :pixel-x (math-caret-site-pixel-x site)
      :pixel-y (math-caret-site-pixel-y site)
      :region (math-caret-site-region site)))
   sites))
