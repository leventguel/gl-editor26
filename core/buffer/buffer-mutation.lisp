(in-package :gl-editor.core.buffer.buffer-core)

#+(or)
(defun rope-post-mutation (buf leaf)
  "After mutating LEAF, check if it needs splitting or merging."
  (multiple-value-bind (left right)
      (rope-split-leaf leaf)
    (cond
      ;; no split
      ((and left (null right))
       nil)

      ;; split happened
      (t
       ;; rebuild rope from lines (simple, safe)
       (let ((new-lines (rope->lines (buffer-rope buf))))
         (setf (buffer-rope buf) (rope-from-lines new-lines))
         (recompute-rope-metrics (buffer-rope buf))
         (buffer-rebuild-line-index buf)

         ;; ⭐ FIX: invalidate caches
         (setf (buffer-lines-cache buf) nil)
         (setf (buffer-dirty-p buf) t))))))

(defun rope-post-mutation (buf leaf)
  (format t "~&[rope-post-mutation] leaf=~A" leaf)
  (multiple-value-bind (left right)
      (rope-split-leaf leaf)
    (format t "~&[rope-post-mutation] split-result left=~A right=~A" left right)
    (cond
      ((and left (null right))
       (format t "~&[rope-post-mutation] no split → nothing to do")
       nil)
      (t
       (format t "~&[rope-post-mutation] split happened → rebuilding rope")
       (let ((new-lines (rope->lines (buffer-rope buf))))
         (format t "~&[rope-post-mutation] new-lines=~A" new-lines)
         (setf (buffer-rope buf) (rope-from-lines new-lines))
         (recompute-rope-metrics (buffer-rope buf))
         (buffer-rebuild-line-index buf)
         (format t "~&[rope-post-mutation] marking dirty")
         (setf (buffer-lines-cache buf) nil)
         (setf (buffer-dirty-p buf) t))))))

;;; ------------------------------------------------------------
;;; Undo/Redo rope native structure and semantics
;;; ------------------------------------------------------------

(defstruct undo-entry
  type        ;; :replace-line, :insert-line, :delete-line, :set-span
  line        ;; line number (for line ops)
  old-text    ;; previous text (for replace/delete)
  new-text    ;; new text (for replace/insert)
  start       ;; start offset (for span ops)
  end         ;; end offset (for span ops)
  old-rope    ;; for undo, rope before mutation
  new-rope    ;; for redo, rope after mutation
  )

#+(or)
(defun buffer-undo (buf)
  (let ((entry (pop (buffer-undo-stack buf))))
    (when entry
      (push entry (buffer-redo-stack buf))
      (case (undo-entry-type entry)
        (:replace-line
         (buffer-replace-line buf
                              (undo-entry-line entry)
                              (undo-entry-old-text entry)))
        (:insert-line
         (buffer-delete-line buf
                             (undo-entry-line entry)))
        (:delete-line
         (buffer-insert-line buf
                             (undo-entry-line entry)
                             (undo-entry-old-text entry)))
        (:set-span
         (buffer-set-span buf
                          (undo-entry-start entry)
                          (undo-entry-end entry)
                          (undo-entry-old-text entry)))))))

#+(or)
(defun buffer-undo (buf)
  (let ((entry (pop (buffer-undo-stack buf))))
    (when entry
      (push entry (buffer-redo-stack buf))

      ;; 1. Try line-level undo first
      (let ((before (buffer-rope buf)))
        (case (undo-entry-type entry)
          (:replace-line
           (buffer-replace-line buf
                                (undo-entry-line entry)
                                (undo-entry-old-text entry)))
          (:insert-line
           (buffer-delete-line buf
                               (undo-entry-line entry)))
          (:delete-line
           (buffer-insert-line buf
                               (undo-entry-line entry)
                               (undo-entry-old-text entry)))
          (:set-span
           (buffer-set-span buf
                            (undo-entry-start entry)
                            (undo-entry-end entry)
                            (undo-entry-old-text entry))))

        ;; 2. If line-level undo succeeded, stop
        (when (rope-equal before (buffer-rope buf))
          (return-from buffer-undo))

        ;; 3. Otherwise, rope rewind fallback
        (let ((old (undo-entry-old-rope entry)))
          (when old
            (setf (buffer-rope buf) (copy-rope old))
            (recompute-rope-metrics (buffer-rope buf))
            (buffer-rebuild-line-index buf)
            (setf (buffer-lines-cache buf) nil)))))))

(defun buffer-undo (buf)
  (let ((entry (pop (buffer-undo-stack buf))))
    (when entry
      (push entry (buffer-redo-stack buf))

      ;; 1. Try line-level undo first
      (let ((before (buffer-rope buf)))
        (case (undo-entry-type entry)
          (:replace-line
           (buffer-replace-line buf
                                (undo-entry-line entry)
                                (undo-entry-old-text entry)))
          (:insert-line
           (buffer-delete-line buf
                               (undo-entry-line entry)))
          (:delete-line
           (buffer-insert-line buf
                               (undo-entry-line entry)
                               (undo-entry-old-text entry)))
          (:set-span
           (buffer-set-span buf
                            (undo-entry-start entry)
                            (undo-entry-end entry)
                            (undo-entry-old-text entry)))
          (:set-lines
           ;; line-level undo cannot handle this → skip
           nil))

        ;; 2. If line-level undo succeeded, stop
        (when (not (rope-equal before (buffer-rope buf)))
          (return-from buffer-undo))

        ;; 3. Otherwise, rope rewind fallback
        (let ((old (undo-entry-old-rope entry)))
          (when old
            (setf (buffer-rope buf) (copy-rope old))
            (recompute-rope-metrics (buffer-rope buf))
            (buffer-rebuild-line-index buf)
            (setf (buffer-lines-cache buf) nil)))))))

#+(or)
(defun buffer-redo (buf)
  (let ((entry (pop (buffer-redo-stack buf))))
    (when entry
      (setf (buffer-undo-in-progress buf) t)
      (unwind-protect
          (progn
            (push entry (buffer-undo-stack buf))
            (case (undo-entry-type entry)
              (:replace-line
               (buffer-replace-line buf
                                    (undo-entry-line entry)
                                    (undo-entry-new-text entry)))
              (:insert-line
               (buffer-insert-line buf
                                   (undo-entry-line entry)
                                   (undo-entry-new-text entry)))
              (:delete-line
               (buffer-delete-line buf
                                   (undo-entry-line entry)))
              (:set-span
               (buffer-set-span buf
                                (undo-entry-start entry)
                                (undo-entry-end entry)
                                (undo-entry-new-text entry)))))
        (setf (buffer-undo-in-progress buf) nil)))))

(defun buffer-redo (buf)
  (let ((entry (pop (buffer-redo-stack buf))))
    (when entry
      (setf (buffer-undo-in-progress buf) t)
      (unwind-protect
          (progn
            (push entry (buffer-undo-stack buf))

            ;; 1. Try line-level redo first
            (let ((before (buffer-rope buf)))
              (case (undo-entry-type entry)
                (:replace-line
                 (buffer-replace-line buf
                                      (undo-entry-line entry)
                                      (undo-entry-new-text entry)))
                (:insert-line
                 (buffer-insert-line buf
                                     (undo-entry-line entry)
                                     (undo-entry-new-text entry)))
                (:delete-line
                 (buffer-delete-line buf
                                     (undo-entry-line entry)))
                (:set-span
                 (buffer-set-span buf
                                  (undo-entry-start entry)
                                  (undo-entry-end entry)
                                  (undo-entry-new-text entry)))
                (:set-lines
                 nil))

              ;; 2. If line-level redo succeeded, stop
              (when (not (rope-equal before (buffer-rope buf)))
                (return-from buffer-redo))

              ;; 3. Otherwise, rope redo fallback
              (let ((new (undo-entry-new-rope entry)))
                (when new
                  (setf (buffer-rope buf) (copy-rope new))
                  (recompute-rope-metrics (buffer-rope buf))
                  (buffer-rebuild-line-index buf)
                  (setf (buffer-lines-cache buf) nil)))))
        (setf (buffer-undo-in-progress buf) nil)))))

#+(or)
(defun buffer-post-mutation-entry (buf type &key line old-text new-text start end old-rope)
  (unless (buffer-undo-in-progress buf)
    (let ((entry (make-undo-entry
                  :type type
                  :line line
                  :old-text old-text
                  :new-text new-text
                  :start start
                  :end end
                  ;; old-rope must be captured by the caller *before* mutation
                  ;; and passed in via :old-rope if you want it; otherwise
                  ;; you can keep only new-rope here.
                  :old-rope (and old-rope (copy-rope old-rope))
                  :new-rope (copy-rope (buffer-rope buf)))))
      (push entry (buffer-undo-stack buf))
      (setf (buffer-redo-stack buf) '()))))

(defun buffer-post-mutation-entry (buf type &key line old-text new-text start end old-rope new-rope)
  (unless (buffer-undo-in-progress buf)
    (let* ((needs-rope-snapshot
             ;; rope snapshot only for multi-line or structural ops
             (member type '(:set-span :set-lines)))
           (entry (make-undo-entry
                   :type type
                   :line line
                   :old-text old-text
                   :new-text new-text
                   :start start
                   :end end
                   :old-rope (when needs-rope-snapshot
                               (copy-rope (buffer-rope buf)))
                   :new-rope nil)))
      (push entry (buffer-undo-stack buf))
      (setf (buffer-redo-stack buf) '()))))

(defun buffer-replace-line (buf n new-text)
  (format t "~&[buffer-replace-line] n=~A new-text=\"~A\"" n new-text)
  (let ((index (buffer-line-index-root buf)))
    (if (and index (buffer-rope buf))
        ;; rope-native
        (multiple-value-bind (leaf local-index)
            (line-index-find-line index n)
          (format t "~&[buffer-replace-line] rope-native leaf=~A local=~A"
                  leaf local-index)
          (let* ((old-line (rope-leaf-get-line leaf local-index))
                 (text    (rope-node-text leaf))
                 (breaks  (rope-node-line-breaks leaf))
                 (nl-count (length breaks))
                 (start (if (= local-index 0)
                            0
                            (1+ (aref breaks (1- local-index)))))
                 ;; end is the logical end of the line (exclusive),
                 ;; i.e. the newline index for non-last lines,
                 ;; or length of text for the last line.
                 (end   (if (< local-index nl-count)
                            (aref breaks local-index)
                            (length text)))
                 (prefix (subseq text 0 start))
                 (suffix (subseq text end)))
            (format t "~&[buffer-replace-line] old-line=\"~A\"" old-line)
            (format t "~&[buffer-replace-line] prefix=\"~A\" suffix=\"~A\"" prefix suffix)
            (rope-leaf-set-text leaf
                                (concatenate 'string prefix new-text suffix))
            (format t "~&[buffer-replace-line] leaf mutated")
            (rope-post-mutation buf leaf)
            (recompute-rope-metrics (buffer-rope buf))
            (buffer-rebuild-line-index buf)
            (setf (buffer-dirty-p buf) t)
            (buffer-post-mutation-entry buf :replace-line
                                        :line n
                                        :old-text old-line
                                        :new-text new-text)
            new-text))

        ;; fallback
        (let* ((lines (buffer-lines buf))
               (len   (length lines)))
          (format t "~&[buffer-replace-line] fallback")
          (unless (and (>= n 0) (< n len))
            (error "buffer-replace-line: index ~A out of range [0,~A]" n (1- len)))
          (let ((old-line (aref lines n)))
            (setf (aref lines n) new-text)
            (setf (buffer-rope buf) (rope-from-lines lines)
                  (buffer-lines-cache buf) lines
                  (buffer-line-index-root buf) (build-line-index-from-rope (buffer-rope buf))
                  (buffer-dirty-p buf) t)
            (buffer-post-mutation-entry buf :replace-line
                                        :line n
                                        :old-text old-line
                                        :new-text new-text)
            new-text)))))

(defun buffer-insert-line (buf n new-text)
  (format t "~&[buffer-insert-line] n=~A new-text=\"~A\"" n new-text)
  (let* ((index (buffer-line-index-root buf))
         (line-count (buffer-line-count buf)))
    (if (and index (buffer-rope buf) (< n line-count))
        ;; rope-native
        (progn
        (multiple-value-bind (leaf local-index)
            (line-index-find-line index n)
          (format t "~&[buffer-insert-line] rope-native leaf=~A local=~A"
                  leaf local-index)
          (let* ((lines (rope-leaf-get-all-lines leaf))
                 (new-lines (append (subseq lines 0 local-index)
                                    (list new-text)
                                    (subseq lines local-index)))
                 (new-text-block
                  (with-output-to-string (out)
                    (loop for i from 0 below (length new-lines) do
                          (write-string (nth i new-lines) out)
                          (when (< i (1- (length new-lines)))
                            (write-char #\Newline out))))))
            (format t "~&[buffer-insert-line] new-lines=~A" new-lines)
            (rope-leaf-set-text leaf new-text-block)
            (rope-post-mutation buf leaf)
            (recompute-rope-metrics (buffer-rope buf))
            (buffer-rebuild-line-index buf)
            (setf (buffer-dirty-p buf) t)
            (buffer-post-mutation-entry buf :insert-line
                                        :line n
                                        :new-text new-text)
            new-text)))
        ;; fallback
        (progn
        (format t "~&[buffer-insert-line] fallback")
        (let* ((lines (buffer-lines buf))
               (len   (length lines)))
          (unless (and (>= n 0) (<= n len))
            (error "buffer-insert-line: index ~A out of range [0,~A]" n len))
          (let ((new (make-array (1+ len)
                                 :element-type 'string
                                 :initial-element ""
                                 :adjustable t
                                 :fill-pointer (1+ len))))
            (loop for i from 0 below n
                  do (setf (aref new i) (aref lines i)))
            (setf (aref new n) new-text)
            (loop for i from n below len
                  do (setf (aref new (1+ i)) (aref lines i)))
            (let* ((rope  (rope-from-lines new))
                   (index (build-line-index-from-rope rope)))
              (setf (buffer-rope buf) rope
                    (buffer-lines-cache buf) new
                    (buffer-line-index-root buf) index
                    (buffer-dirty-p buf) t)
              new-text)))))))

(defun buffer-delete-line (buf n)
  (format t "~&[buffer-delete-line] n=~A" n)
  (let* ((index (buffer-line-index-root buf))
         (line-count (buffer-line-count buf)))
    (if (and index (buffer-rope buf) (< n line-count))
        ;; rope-native
        (progn
        (multiple-value-bind (leaf local-index)
            (line-index-find-line index n)
          (format t "~&[buffer-delete-line] rope-native leaf=~A local=~A"
                  leaf local-index)
          (let* ((lines (rope-leaf-get-all-lines leaf))
                 (deleted (nth local-index lines))
                 (new-lines (append (subseq lines 0 local-index)
                                    (subseq lines (1+ local-index))))
                 (new-text-block
                  (with-output-to-string (out)
                    (loop for i from 0 below (length new-lines) do
                          (write-string (nth i new-lines) out)
                          (when (< i (1- (length new-lines)))
                            (write-char #\Newline out))))))
            (format t "~&[buffer-delete-line] deleted=\"~A\"" deleted)
            (rope-leaf-set-text leaf new-text-block)
            (rope-post-mutation buf leaf)
            (recompute-rope-metrics (buffer-rope buf))
            (buffer-rebuild-line-index buf)
            (setf (buffer-dirty-p buf) t)
            (buffer-post-mutation-entry buf :delete-line
                                        :line n
                                        :old-text deleted)
            deleted)))
        ;; fallback
        (progn
          (format t "~&[buffer-delete-line] fallback")
          (let* ((lines (buffer-lines buf))
                 (len   (length lines)))
            (unless (and (>= n 0) (< n len))
              (error "buffer-delete-line: index ~A out of range [0,~A]" n (1- len)))
            (let ((deleted (aref lines n)))
              (format t "~&[buffer-delete-line] deleted=\"~A\"" deleted)
              (let ((new (make-array (1- len)
                                     :element-type 'string
                                     :initial-element ""
                                     :adjustable t
                                     :fill-pointer (1- len))))
                (loop for i from 0 below n
                      do (setf (aref new i) (aref lines i)))
                (loop for i from (1+ n) below len
                      for j from n
                      do (setf (aref new j) (aref lines i)))
                (let* ((rope  (rope-from-lines new))
                       (index (build-line-index-from-rope rope)))
                  (setf (buffer-rope buf) rope
                        (buffer-lines-cache buf) new
                        (buffer-line-index-root buf) index
                        (buffer-dirty-p buf) t)
                  deleted))))))))

#+(or)
(defun buffer-set-lines (buf new-lines)
  (format t "~&[buffer-set-lines] new-lines=~A" new-lines)
  (setf (buffer-rope buf) (rope-from-lines new-lines)
        (buffer-lines-cache buf) new-lines
        (buffer-dirty-p buf) t)
  new-lines)

(defun buffer-set-lines (buf new-lines)
  (format t "~&[buffer-set-lines] new-lines=~A" new-lines)
  (let ((old-rope (buffer-rope buf)))
    (setf (buffer-rope buf) (rope-from-lines new-lines)
          (buffer-lines-cache buf) new-lines
          (buffer-dirty-p buf) t)

    (buffer-rebuild-line-index buf)
    (recompute-rope-metrics (buffer-rope buf))

    (buffer-post-mutation-entry buf :set-lines
                                :old-rope old-rope)
    new-lines))

(defun buffer-set-span (buf start-offset end-offset new-text)
  (format t "~&[buffer-set-span] start=~A end=~A new=\"~A\""
          start-offset end-offset new-text)
  (let ((old-text (buffer-get-span buf start-offset end-offset)))
    (format t "~&[buffer-set-span] old-text=\"~A\"" old-text)

    (buffer-delete-text buf start-offset end-offset)
    (buffer-insert-text buf start-offset new-text)

    (buffer-post-mutation-entry buf :set-span
                                :start    start-offset
                                :end      end-offset
                                :old-text old-text
                                :new-text new-text)

    (setf (buffer-dirty-p buf) t)
    new-text))

;; flat version of buffer-set-span

(defun buffer-set-flat-span (buf start-flat end-flat new-text)
  (format t "~&[buffer-set-flat-span] start-flat=~A end-flat=~A new=\"~A\""
          start-flat end-flat new-text)
  (let* ((start (buffer-flat->offset buf start-flat))
         ;; end-flat is EXCLUSIVE → map end-flat-1, then bump column by 1
         (end-1 (buffer-flat->offset buf (max 0 (1- end-flat))))
         (end   (cons (car end-1) (1+ (cdr end-1)))))
    (format t "~&[buffer-set-flat-span] → start=~A end=~A" start end)
    (buffer-set-span buf start end new-text)))

(defun buffer-insert-text (buf offset text)
  (format t "~&[buffer-insert-text] offset=~A text=\"~A\"" offset text)
  (destructuring-bind (line . col) offset
    (let* ((parts (split-lines-preserve-empty text))
           (count (length parts)))
      (format t "~&[buffer-insert-text] parts=~A" parts)
      (cond
        ((= count 1)
         (let* ((old (buffer-line buf line))
                (prefix (subseq old 0 col))
                (suffix (subseq old col)))
           (format t "~&[buffer-insert-text] single-line prefix=\"~A\" suffix=\"~A\"" prefix suffix)
           (buffer-replace-line buf line
                                (concatenate 'string prefix (car parts) suffix))))

        (t
         (let* ((old (buffer-line buf line))
                (prefix (subseq old 0 col))
                (suffix (subseq old col)))
           (format t "~&[buffer-insert-text] multi-line prefix=\"~A\" suffix=\"~A\"" prefix suffix)

           (buffer-replace-line buf line
                                (concatenate 'string prefix (car parts)))

           (loop for i from 1 below (1- count) do
                 (format t "~&[buffer-insert-text] inserting middle line ~A" (nth i parts))
                 (buffer-insert-line buf (1+ line) (nth i parts)))

           (format t "~&[buffer-insert-text] inserting last line ~A"
                   (car (last parts)))
           (buffer-insert-line buf (+ line (1- count))
                               (concatenate 'string (car (last parts)) suffix))))))))

(defun buffer-delete-text (buf start-offset end-offset)
  (format t "~&[buffer-delete-text] start=~A end=~A" start-offset end-offset)
  (destructuring-bind (start-line . start-col) start-offset
    (destructuring-bind (end-line . end-col) end-offset
      (cond
        ((= start-line end-line)
         (format t "~&[buffer-delete-text] single-line")
         (let* ((old (buffer-line buf start-line))
                (prefix (subseq old 0 start-col))
                (suffix (if (< end-col (length old))
                   (subseq old end-col)
                   "")))
           (format t "~&[buffer-delete-text] prefix=\"~A\" suffix=\"~A\"" prefix suffix)
           (buffer-replace-line buf start-line
                                (concatenate 'string prefix suffix))))

        (t
         (format t "~&[buffer-delete-text] multi-line")
         (let* ((old-start (buffer-line buf start-line))
                (prefix (subseq old-start 0 start-col)))
           (format t "~&[buffer-delete-text] new-start-line=\"~A\"" prefix)
           (buffer-replace-line buf start-line prefix))

         (let* ((old-end (buffer-line buf end-line))
                (suffix (subseq old-end end-col)))
           (format t "~&[buffer-delete-text] new-end-line=\"~A\"" suffix)
           (buffer-replace-line buf end-line suffix))

         (loop for line from (1+ start-line) below end-line do
               (format t "~&[buffer-delete-text] deleting middle line ~A" line)
               (buffer-delete-line buf (1+ start-line))))))))
