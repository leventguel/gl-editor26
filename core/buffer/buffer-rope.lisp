(in-package :gl-editor.core.buffer.buffer-core)

;;; ------------------------------------------------------------
;;; Rope backend with auto-chunking (~4 KB leaves)
;;; ------------------------------------------------------------
;;; This is the storage layer of the editor. The rest of the editor
;;; still thinks in terms of *lines*; the rope stores text internally
;;; in ~4 KB *chunks* (groups of lines), so large files stay fast.
;;;
;;; - Lines: logical editor lines (what geometry/selection/rendering see)
;;; - Chunks: internal storage blocks (~4 KB of text, multiple lines)
;;; - Rope: balanced binary tree of chunks
;;;
;;; We always rebuild the rope from a vector of lines using chunking,
;;; and build a *balanced* tree from those chunks. This keeps operations
;;; O(log n) and future-proofs the editor for huge files, ASTs, and
;;; incremental lexing/parsing.
;;; ------------------------------------------------------------

(defparameter *rope-chunk-size* 4096
  "Target chunk size in bytes for rope leaves (~4 KB).")

(defparameter *rope-chunk-max-size* 4096)   ; split if leaf text > this
(defparameter *rope-chunk-min-size* 1024)   ; merge if leaf text < this

;;; ------------------------------------------------------------
;;; Rope node (with cached line-break offsets)
;;; ------------------------------------------------------------
;;; Leaf nodes store:
;;;   - text: the chunk
;;;   - line-breaks: offsets of each newline inside the chunk
;;;   - length: total characters
;;;   - newline-count: number of newline characters
;;;
;;; Internal nodes store:
;;;   - left/right children
;;;   - aggregated length
;;;   - aggregated newline-count
;;;   - no line-breaks (only leaves need them)
;;; ------------------------------------------------------------

(defstruct rope-node
  left
  right
  (elements #() :type (simple-vector)) ;; new
  (text "" :type string)               ;; chunk text (leaf only), legacy still used by rest
  (length 0 :type fixnum)              ;; total characters in subtree
  (line-count 0 :type fixnum)          ;; total lines count
  (newline-count 0 :type fixnum)       ;; total newlines in subtree
  (line-breaks #() :type (simple-vector)) ;; newline offsets (leaf only)
  )

#+(or)
(defun compute-line-breaks (text)
  "Return a vector of character offsets of each #\\Newline in TEXT."
  (let ((breaks '()))
    (loop for i from 0 below (length text)
          for ch = (char text i)
          when (char= ch #\Newline)
            do (push i breaks))
    (coerce (nreverse breaks) 'simple-vector)))

(defun compute-line-breaks (elements)
  (let ((breaks '()))
    (loop for i from 0 below (length elements)
          when (eql (aref elements i) #\Newline)
            do (push i breaks))
    (coerce (nreverse breaks) 'simple-vector)))

#+(or)
(defun make-rope-leaf (text)
  "Create a leaf node holding a chunk of text, with cached line-break offsets."
  (let ((len (length text)))
    (make-rope-node
     :left nil
     :right nil
     :text text
     :length len
     :line-count 0
     :newline-count (loop for ch across text
                       count (char= ch #\Newline))
     :line-breaks (compute-line-breaks text))))

(defun make-rope-leaf (text)
  (let* ((chars (coerce text 'simple-vector))   ;; temporary: chars only
         (breaks (compute-line-breaks chars)))
    (make-rope-node
     :left nil
     :right nil
     :elements chars
     :text text
     :length (length chars)
     :line-count 0
     :newline-count (length breaks)
     :line-breaks breaks)))

(defun copy-rope (node)
  "Deep copy of a rope-node tree."
  (when node
    (make-rope-node
     :left  (copy-rope (rope-node-left node))
     :right (copy-rope (rope-node-right node))
     :text  (rope-node-text node)
     :length (rope-node-length node)
     :line-count (rope-node-line-count node)
     :newline-count (rope-node-newline-count node)
     :line-breaks (copy-seq (rope-node-line-breaks node)))))

(defun rope-equal (a b)
  "Return T if two ropes have identical structure and text."
  (and (equal (rope->lines a)
              (rope->lines b))))

(defun recompute-rope-metrics (node)
  (when node
    (let ((left  (rope-node-left node))
          (right (rope-node-right node)))
      (cond
        ;; leaf: metrics from its own text
        ((and (null left) (null right))
         (let* ((text (rope-node-text node))
                (breaks (compute-line-breaks text)))
           (setf (rope-node-length node) (length text)
                 (rope-node-line-breaks node) breaks
                 (rope-node-line-count node)
                 (if (= (length breaks) 0)
                     1
                     (1+ (length breaks))))))

        ;; internal: metrics are sums of children
        (t
         (recompute-rope-metrics left)
         (recompute-rope-metrics right)
         (setf (rope-node-length node)
               (+ (if left  (rope-node-length left)  0)
                  (if right (rope-node-length right) 0))
               (rope-node-newline-count node)
               (+ (if left  (rope-node-newline-count left)  0)
                  (if right (rope-node-newline-count right) 0))
               ;; line-breaks for internal nodes can be NIL or an aggregate,
               ;; but chunk-line-count must only ever be called on leaves.
               (rope-node-line-breaks node) #()))))
    node))

(defun make-rope-node-internal (left right)
  "Create an internal node combining LEFT and RIGHT subtrees."
  (recompute-rope-metrics
   (make-rope-node
    :left left
    :right right
    :text "")))

;;; ------------------------------------------------------------
;;; Rope helpers: emptiness, height, flattening
;;; ------------------------------------------------------------

(defun rope-empty-p (node)
  "Return T if NODE is effectively empty."
  (or (null node)
      (and (null (rope-node-left node))
           (null (rope-node-right node))
           (string= (rope-node-text node) ""))))

(defun rope-height (node)
  "Compute the height of the rope tree (for balancing heuristics)."
  (if (null node)
      0
      (1+ (max (rope-height (rope-node-left node))
               (rope-height (rope-node-right node))))))

(defun rope-flatten (node)
  "Flatten the rope into a single string (all chunks concatenated).
This is used to build line snapshots and for debugging."
  (with-output-to-string (out)
    (labels ((walk (n)
               (when n
                 (if (and (null (rope-node-left n))
                          (null (rope-node-right n)))
                     (write-string (rope-node-text n) out)
                     (progn
                       (walk (rope-node-left n))
                       (walk (rope-node-right n))))))
             )
      (walk node))))

(defun rope->lines (node)
  "Flatten rope to a vector of lines (without trailing newline).
This is the snapshot used by geometry/selection/rendering.
Internally, the rope stores chunks; externally, the editor sees lines."
  (let* ((text (rope-flatten node))
         (lines (split-lines-preserve-empty text)))
    (make-array (length lines)
                :initial-contents lines
                :adjustable t
                :fill-pointer (length lines))))

;;; -------------------------------------------------------------
;;; Chunking: build chunks from lines (~4 KB each, newline-aware)
;;; -------------------------------------------------------------

(defun lines->chunks (lines)
  "Group LINES into ~4 KB chunks of text.
Each chunk is a string containing multiple lines separated by #\\Newline.
We aim for *rope-chunk-size* bytes, but only split at line boundaries."
  (let ((chunks '())
        (current (make-string-output-stream))
        (current-len 0))
    (labels ((flush-current ()
               (let ((chunk (get-output-stream-string current)))
                 (when (> (length chunk) 0)
                   (push chunk chunks))
                 (setf current (make-string-output-stream))
                 (setf current-len 0))))
      (loop for i from 0 below (length lines) do
            (let ((line (aref lines i)))
              ;; write line into current chunk
              (write-string line current)
              (incf current-len (length line))
              ;; add newline if not the last line
              (when (< i (1- (length lines)))
                (write-char #\Newline current)
                (incf current-len 1))
              ;; if we are past target size, flush at this line boundary
              (when (>= current-len *rope-chunk-size*)
                (flush-current))))
      ;; flush any remaining text
      (flush-current)
      ;; return chunks in original order
      (nreverse chunks))))

(defun rope-from-chunks (chunks)
  "Build a balanced rope from a list of chunk strings."
  (labels ((build (start end)
             (let ((count (- end start)))
               (cond
                 ((= count 0) nil)
                 ((= count 1)
                  (make-rope-leaf (nth start chunks)))
                 (t
                  (let* ((mid (+ start (floor count 2)))
                         (left (build start mid))
                         (right (build mid end)))
                    (make-rope-node-internal left right)))))))
    (build 0 (length chunks))))

(defun rope-from-lines (lines)
  "Build a balanced, chunked rope from a vector of lines.
This is the main constructor used by the buffer backend."
  (let ((chunks (lines->chunks lines)))
    (rope-from-chunks chunks)))

;;; ------------------------------------------------------------
;;; Rope concat with simple balancing heuristic
;;; ------------------------------------------------------------

(defun rebalance-rope (node)
  "Rebalance NODE if its subtrees are too skewed.
For now, we use a simple height-based heuristic: if the height
difference between left and right exceeds 1, we flatten and rebuild
from lines. This is cheap enough and keeps the tree reasonably balanced."
  (when node
    (let ((left  (rope-node-left node))
          (right (rope-node-right node)))
      (if (and left right
               (> (abs (- (rope-height left)
                          (rope-height right)))
                  1))
          (rope-from-lines (rope->lines node))
          node))))

(defun rope-concat (a b)
  "Concatenate two ropes, rebalancing if necessary."
  (cond
    ((rope-empty-p a) b)
    ((rope-empty-p b) a)
    (t
     (rebalance-rope (make-rope-node-internal a b)))))

(defun rope-split-leaf (leaf)
  "Split LEAF into two leaves if its text is too large.
Returns two new leaves."
  (let* ((text (rope-node-text leaf))
         (len  (length text)))
    (if (<= len *rope-chunk-max-size*)
        (values leaf nil)   ; no split needed
        ;; split roughly in half at a newline boundary if possible
        (let* ((mid (floor len 2))
               ;; try to split at nearest newline to mid
               (split-pos (or (position #\Newline text :start mid :end len)
                              (position #\Newline text :end mid :from-end t)
                              mid))
               (left-text  (subseq text 0 split-pos))
               (right-text (subseq text split-pos)))
          (values
           (make-rope-leaf left-text)
           (make-rope-leaf right-text))))))

(defun rope-merge-leaves (left right)
  "Merge two adjacent leaves if their combined size is small."
  (let* ((lt (rope-node-text left))
         (rt (rope-node-text right))
         (combined (concatenate 'string lt rt)))
    (if (<= (length combined) *rope-chunk-min-size*)
        (make-rope-leaf combined)
        nil)))

;;; ------------------------------------------------------------
;;; Rope split at character index (not heavily used yet)
;;; ------------------------------------------------------------

(defun rope-split (node index)
  "Split NODE at character INDEX, returning (values left right).
This is a character-based split on the flattened text. For now,
we keep it simple; later, flat offsets and line indices can use
more sophisticated logic."
  (labels ((split-node (n idx)
             (cond
               ((null n)
                (values nil nil))
               ((and (null (rope-node-left n))
                     (null (rope-node-right n)))
                (let* ((txt (rope-node-text n))
                       (len (length txt)))
                  (cond
                    ((<= idx 0)
                     (values nil n))
                    ((>= idx len)
                     (values n nil))
                    (t
                     (values (make-rope-leaf (subseq txt 0 idx))
                             (make-rope-leaf (subseq txt idx)))))))
               (t
                (let* ((left  (rope-node-left n))
                       (right (rope-node-right n))
                       (llen  (if left (rope-node-length left) 0)))
                  (if (< idx llen)
                      (multiple-value-bind (l1 l2)
                          (split-node left idx)
                        (values l1 (rebalance-rope
                                    (make-rope-node-internal l2 right))))
                      (multiple-value-bind (r1 r2)
                          (split-node right (- idx llen))
                        (values (rebalance-rope
                                 (make-rope-node-internal left r1))
                                r2))))))))
    (split-node node index)))

;;; ------------------------------------------------------------
;;; Internal cache helpers
;;; ------------------------------------------------------------

(defun rope-leaf-get-line (leaf local-index)
  (let* ((text   (rope-node-text leaf))
         (breaks (rope-node-line-breaks leaf))
         (nl-count (length breaks)))
    (cond
      ;; first line
      ((= local-index 0)
       (subseq text 0 (if (> nl-count 0) (aref breaks 0) (length text))))

      ;; lines ending at a newline
      ((< local-index nl-count)
       (let ((start (1+ (aref breaks (1- local-index))))
             (end   (aref breaks local-index)))
         (subseq text start end)))

      ;; last line (after final newline)
      (t
       (let ((start (if (> nl-count 0)
                        (1+ (aref breaks (1- nl-count)))
                        0)))
         (subseq text start (length text)))))))

(defun rope-leaf-get-all-lines (leaf)
  "Return a list of all logical lines stored in LEAF."
  (let* ((text   (rope-node-text leaf))
         (breaks (rope-node-line-breaks leaf))
         (nl-count (length breaks))
         (lines '()))
    (loop for i from 0 to nl-count do
          (let* ((start (if (= i 0)
                            0
                            (1+ (aref breaks (1- i)))))
                 (end   (if (< i nl-count)
                            (aref breaks i)
                            (length text))))
            (push (subseq text start end) lines)))
    (nreverse lines)))

(defun rope-leaf-set-text (leaf new-text)
  "Replace LEAF's text with NEW-TEXT and recompute metrics."
  (setf (rope-node-text leaf) new-text
        (rope-node-length leaf) (length new-text)
        (rope-node-line-breaks leaf) (compute-line-breaks new-text)
        (rope-node-newline-count leaf)
        (loop for ch across new-text
              count (char= ch #\Newline)))
  leaf)
