;;;; segment.lisp

(in-package #:gl-editor.core.document)

(defstruct segment
  (type nil))

;; A generic boundary can be anything
;; A segment boundary is only known to the document
;; A generic boundary outside of segmants is logically a fragment boundary
;; but the document system will have no idea about fragments, those come in later systems
;; this is a inter segment boundary not intra
(defstruct (segment-boundary
	     (:include segment
		       (type :segment-boundary)))
  boundary-kind)

(defstruct (intra-segment-boundary
             (:include boundary))
  boundary-type
  kind
  owner
  target-node)

(defstruct (text-segment
             (:include segment
		       (type :text)))
  text)

(defstruct (math-segment
             (:include segment
                       (type :math)))
  source
  entry-boundary
  ast
  exit-boundary
  (caret nil))
