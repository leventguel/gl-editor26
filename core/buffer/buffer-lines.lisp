(in-package :gl-editor.core.buffer.buffer-core)

;;; ------------------------------------------------------------
;;; Line index tree (binary, ranges mapped to rope leaves)
;;; ------------------------------------------------------------

(defstruct line-index-node
  left
  right
  (start-line 0 :type fixnum)   ;; inclusive
  (end-line 0 :type fixnum)     ;; inclusive
  leaf                          ;; rope-node for leaf nodes, NIL for internal
  )

(defun chunk-line-count (leaf)
  "Return the number of logical lines in a rope LEAF chunk.
This must match rope->lines, which uses split-sequence on #\\Newline."
  (let* ((text (rope-node-text leaf))
         (nl-count (length (rope-node-line-breaks leaf))))
    (if (= nl-count 0)
        1
        (1+ nl-count))))

(defun build-line-index-from-rope (rope)
  "Build a balanced line index tree from ROPE.
Each leaf in the index corresponds to a rope leaf and covers a contiguous
range of global line numbers."
  (let ((leaf-descriptors '())
        (current-start 0))
    (labels ((walk (node)
               (when node
                 (if (and (null (rope-node-left node))
                          (null (rope-node-right node)))
                     (let* ((lines-in-chunk (chunk-line-count node))
                            (start current-start)
                            (end (+ start (max 0 (1- lines-in-chunk)))))
                       (push (list node start end) leaf-descriptors)
                       (setf current-start (+ current-start lines-in-chunk)))
                     (progn
                       (walk (rope-node-left node))
                       (walk (rope-node-right node))))))
             (build-balanced (items)
               (let ((count (length items)))
                 (cond
                   ((= count 0) nil)
                   ((= count 1)
                    (destructuring-bind (leaf start end) (car items)
                      (make-line-index-node
                       :left nil
                       :right nil
                       :start-line start
                       :end-line end
                       :leaf leaf)))
                   (t
                    (let* ((mid (floor count 2))
                           (left-items (subseq items 0 mid))
                           (right-items (subseq items mid count))
                           (left-node (build-balanced left-items))
                           (right-node (build-balanced right-items))
                           (start (line-index-node-start-line left-node))
                           (end (line-index-node-end-line right-node)))
                      (make-line-index-node
                       :left left-node
                       :right right-node
                       :start-line start
                       :end-line end
                       :leaf nil)))))))
      (walk rope)
      (build-balanced (nreverse leaf-descriptors)))))

(defun line-index-find-line (root n)
  "Given ROOT of the line index tree and global line N (0-based),
return (values leaf local-line-index) where LEAF is a rope leaf node
and LOCAL-LINE-INDEX is the line index inside that chunk."
  (labels ((locate (node)
             (unless node
               (error "line-index-find-line: no node for line ~A" n))
             (if (line-index-node-leaf node)
                 (let ((start (line-index-node-start-line node))
                       (end   (line-index-node-end-line node)))
                   (unless (and (>= n start) (<= n end))
                     (error "line-index-find-line: line ~A not in range [~A,~A]"
                            n start end))
                   (values (line-index-node-leaf node)
                           (- n start)))
                 (let ((left  (line-index-node-left node))
                       (right (line-index-node-right node)))
                   (cond
                     ((and left (<= n (line-index-node-end-line left)))
                      (locate left))
                     ((and right (>= n (line-index-node-start-line right)))
                      (locate right))
                     (t
                      (error "line-index-find-line: line ~A not found in tree" n)))))))
    (locate root)))

(defun buffer-rebuild-line-index (buf)
  "Rebuild the line index tree for BUF from its rope."
  (let ((rope (buffer-rope buf)))
    (when rope
      (setf (buffer-line-index-root buf)
            (build-line-index-from-rope rope)))))

;;; ------------------------------------------------------------
;;; Flat offset API: helpers (internal)
;;; ------------------------------------------------------------

#+(or)
(defun buffer-offset->flat (buf offset)
  "Convert (line . column) OFFSET into a flat character index."
  (destructuring-bind (line col) offset
    (let ((index (buffer-line-index-root buf)))
      (if (and index (buffer-rope buf))
          ;; rope-native: sum lengths of all previous lines
          (let ((flat 0))
            (loop for i from 0 below line do
                  (multiple-value-bind (leaf local)
                      (line-index-find-line index i)
                    (incf flat (length (rope-leaf-get-line leaf local)))
                    (incf flat 1))) ;; newline
            (+ flat col))
          ;; fallback: use cached lines
          (let ((flat 0)
                (lines (buffer-lines buf)))
            (loop for i from 0 below line do
                  (incf flat (length (aref lines i)))
                  (incf flat 1))
            (+ flat col))))))

#+(or)
(defun buffer-offset->flat (buf offset)
  (destructuring-bind (line col) offset
    (let ((index (buffer-line-index-root buf)))
      (if (and index (buffer-rope buf))
          ;; rope-native: sum lengths of all previous lines
          (let ((flat 0))
            (loop for i from 0 below line do
                  (multiple-value-bind (leaf local)
                      (line-index-find-line index i)
                    (incf flat (length (rope-leaf-get-line leaf local)))
                    (incf flat 1))) ;; newline
            (+ flat col))
          ;; fallback: use cached lines
          (let ((flat 0)
                (lines (buffer-lines buf)))
            (loop for i from 0 below line do
                  (incf flat (length (aref lines i)))
                  (incf flat 1))
            (+ flat col))))))

#+(or)
(defun buffer-offset->flat (buf offset)
  (destructuring-bind (line . col) offset
    (let ((index (buffer-line-index-root buf)))
      (if (and index (buffer-rope buf))
          (let ((flat 0))
            (loop for i from 0 below line do
                  (multiple-value-bind (leaf local)
                      (line-index-find-line index i)
                    (let* ((text (rope-leaf-get-line leaf local))
                           (len  (length text)))
                      ;; only add newline if this is NOT the last logical line in the leaf
                      (incf flat len)
                      (when (< i (1- (chunk-line-count leaf)))
                        (incf flat 1)))))
            (+ flat col)
          (let ((flat 0)
                (lines (buffer-lines buf)))
            (loop for i from 0 below line do
              (incf flat (1+ (length (aref lines i))))) ;; include newline
            (+ flat col)))))))

(defun buffer-offset->flat (buf offset)
  "Convert (line . column) OFFSET into a flat character index (no newlines)."
  (destructuring-bind (line . col) offset
    (let ((index (buffer-line-index-root buf)))
      (if (and index (buffer-rope buf))
          ;; rope-native: sum lengths of all previous lines (no newlines)
          (let ((flat 0))
            (loop for i from 0 below line do
              (multiple-value-bind (leaf local)
                  (line-index-find-line index i)
                (let* ((text (rope-leaf-get-line leaf local))
                       (len  (length text)))
                  (incf flat len))))
            (+ flat col))
          ;; fallback: use cached lines
          (let ((flat 0)
                (lines (buffer-lines buf)))
            (loop for i from 0 below line do
              (incf flat (length (aref lines i))))
            (+ flat col))))))


#+(or)
(defun buffer-flat->offset (buf flat)
  "Convert FLAT character index into (line . column)."
  (let ((index (buffer-line-index-root buf)))
    (if (and index (buffer-rope buf))
        ;; rope-native
        (let ((remaining flat)
              (line 0))
          (loop
            (multiple-value-bind (leaf local)
                (line-index-find-line index line)
              (let* ((text (rope-leaf-get-line leaf local))
                     (len  (length text)))
                (cond
                  ((< remaining len)
                   (return (cons line remaining)))
                  (t
                   ;; skip this line + newline
                   (decf remaining (+ len 1))
                   (incf line)))))))
        ;; fallback: cached lines
        (let ((remaining flat)
              (line 0)
              (lines (buffer-lines buf)))
          (loop
            (let* ((text (aref lines line))
                   (len  (length text)))
              (cond
                ((< remaining len)
                 (return (cons line remaining)))
                (t
                 (decf remaining (+ len 1))
                 (incf line)))))))))

#+(or)
(defun buffer-flat->offset (buf flat)
  "Convert FLAT character index into (line . column)."
  (let ((index (buffer-line-index-root buf)))
    (if (and index (buffer-rope buf))
        ;; rope-native
        (let ((remaining flat)
              (line 0))
          (loop
            (multiple-value-bind (leaf local)
                (line-index-find-line index line)
              (let* ((text (rope-leaf-get-line leaf local))
                     (len  (length text))
                     ;; number of logical lines in this leaf
                     (lines-in-leaf (chunk-line-count leaf))
                     ;; is this the last logical line in the leaf?
                     (last-line? (= local (1- lines-in-leaf))))
                (cond
                  ;; inside this line
                  ((< remaining len)
                   (return (cons line remaining)))

                  ;; skip this line
                  (t
                   ;; subtract line length
                   (decf remaining len)
                   ;; subtract newline ONLY if not last line
                   (unless last-line?
                     (decf remaining 1))
                   ;; move to next line
                   (incf line)))))))
        ;; fallback: cached lines
        (let ((remaining flat)
              (line 0)
              (lines (buffer-lines buf)))
          (loop
            (let* ((text (aref lines line))
                   (len  (length text))
                   (last-line? (= line (1- (length lines)))))
              (cond
                ((< remaining len)
                 (return (cons line remaining)))
                (t
                 (decf remaining len)
                 (unless last-line?
                   (decf remaining 1))
                 (incf line)))))))))

#+(or)
(defun buffer-flat->offset (buf flat)
  "Convert FLAT character index into (line . column) (no newlines)."
  (let ((index (buffer-line-index-root buf)))
    (if (and index (buffer-rope buf))
        ;; rope-native
        (let ((remaining flat)
              (line 0))
          (loop
            (multiple-value-bind (leaf local)
                (line-index-find-line index line)
              (let* ((text (rope-leaf-get-line leaf local))
                     (len  (length text)))
                (cond
                  ((< remaining len)
                   (return (cons line remaining)))
                  (t
                   (decf remaining len)
                   (incf line)))))))
        ;; fallback: cached lines
        (let ((remaining flat)
              (line 0)
              (lines (buffer-lines buf)))
          (loop
            (let* ((text (aref lines line))
                   (len  (length text)))
              (cond
                ((< remaining len)
                 (return (cons line remaining)))
                (t
                 (decf remaining len)
                 (incf line)))))))))

(defun buffer-flat->offset (buf flat)
  "Convert FLAT character index into (line . column) (no newlines)."
  (let ((index (buffer-line-index-root buf)))
    (if (and index (buffer-rope buf))
        ;; rope-native (you should add similar clamping there)
        (let ((remaining flat)
              (line 0))
          (loop
            (multiple-value-bind (leaf local)
                (line-index-find-line index line)
              (let* ((text (rope-leaf-get-line leaf local))
                     (len  (length text)))
                (cond
                  ((< remaining len)
                   (return (cons line remaining)))
                  ;; at or past end of buffer → clamp to last char
                  ((= line (1- (buffer-line-count buf)))
                   (return (cons line len)))
                  (t
                   (decf remaining len)
                   (incf line)))))))
        ;; fallback: cached lines
        (let* ((lines (buffer-lines buf))
               (total 0))
          (loop for i from 0 below (length lines) do
                (incf total (length (aref lines i))))
          ;; clamp flat to [0,total]
          (when (> flat total)
            (setf flat total))
          (let ((remaining flat)
                (line 0))
            (loop
              (let* ((text (aref lines line))
                     (len  (length text)))
                (cond
                  ((< remaining len)
                   (return (cons line remaining)))
                  ((= line (1- (length lines)))
                   (return (cons line len)))
                  (t
                   (decf remaining len)
                   (incf line))))))))))
