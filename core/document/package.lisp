;;;; core/document/package.lisp

(defpackage #:gl-editor.core.document
  (:use #:cl)

  (:export

   ;; source-range
   #:source-range
   #:make-source-range
   #:source-range-start
   #:source-range-end
   
   ;; document-node
   #:document-node
   #:make-document-node
   #:document-node-range
   #:document-node-parent
   #:document-node-children
   
   ;; boundary
   #:boundary
   #:make-boundary
   #:boundary-type
   
   ;; internal boundary
   #:internal-boundary
   #:make-internal-boundary
   #:internal-boundary-boundary-type
   #:internal-boundary-kind
   #:internal-boundary-owner
   #:internal-boundary-target-node
   
   ;; segment
   #:segment
   #:make-segment
   #:segment-type
   #:segment-p

   ;; segment-boundary
   #:segment-boundary
   #:make-segment-boundary
   #:segment-boundary-type
   #:segment-boundary-boundary-kind

   ;; intra-segment-boundary
   #:intra-segment-boundary
   #:make-intra-segment-boundary
   #:intra-segment-boundary-type
   #:intra-segment-boundary-boundary-type
   #:intra-segment-boundary-kind
   #:intra-segment-boundary-owner
   #:intra-segment-boundary-target-node
   
   #:text-segment
   #:make-text-segment
   #:text-segment-text
   #:text-segment-p
   
   #:math-segment
   #:make-math-segment
   #:math-segment-source
   #:math-segment-entry-boundary
   #:math-segment-ast
   #:math-segment-exit-boundary
   #:math-segment-p
   
   #:make-text-segment
   #:make-math-segment

   ;; line
   #:document-line
   #:make-document-line
   #:document-line-segments

   ;; position
   #:document-position
   #:make-document-position
   #:document-position-line
   #:document-position-logical-column
   #:document-position-anchor
   #:document-position-kind
   
   ;; math anchor
   #:math-anchor
   #:make-math-anchor
   #:math-anchor-node
   #:math-anchor-region
   #:math-anchor-offset
   #:math-anchor-role
   
   ;; operations
   #:string->document-line
   #:document-line-text
   #:document-line-math
   #:document-line-segment-count))
