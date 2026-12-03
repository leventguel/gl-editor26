(in-package #:gl-editor.core.document)

;; A boundary is a signifier of change between anything
;; either of the same type or of a different type
;; this is the generic boundary object and is external to other objects itself
(defstruct boundary
  (type nil))

;; An internal boundary is a signifier of change
;; in the segment itself
;; usually not needed
;; however in nested environments this might be necessary
;; these are all in-segment kind of boundaries and have nothing to do with
;; the generic boundary object which is interspersed between segments and external to them.

(defstruct internal-boundary
  boundary-type   ;; :text :math etc.
  kind            ;; :entry :exit
  owner
  target-node)
