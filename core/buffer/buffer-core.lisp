(defpackage :gl-editor.core.buffer.buffer-core
  (:use :cl)
  (:export
   ;; buffer struct + core API
   :buffer
   :buffer-rope
   :buffer-lines-cache
   :buffer-dirty-p
   :buffer-path
   :buffer-undo-stack
   :buffer-redo-stack
   :buffer-undo-in-progress
   :make-buffer
   :split-lines-preserve-empty
   :make-buffer-from-text
   :strip-trailing-whitespace
   :strip-final-empty-lines
   :load-buffer-from-file
   :save-buffer-to-file
   :buffer-max-line-length

   ;; line API
   :buffer-line
   :buffer-lines
   :buffer-line-count
   :buffer-replace-line
   :buffer-insert-line
   :buffer-delete-line
   :buffer-copy-lines
   :buffer-set-lines
   :buffer-length
   :buffer-get-char
   :buffer-substring

   ;; span API
   :buffer-get-span
   :buffer-set-span
   :buffer-insert-text
   :buffer-delete-text))

(in-package :gl-editor.core.buffer.buffer-core)

;;; ------------------------------------------------------------
;;; Buffer struct (rope backend)
;;; ------------------------------------------------------------

(defstruct buffer
  (rope nil)            ;; rope-node or NIL (chunked, balanced text storage)
  (lines-cache nil)     ;; vector of strings (snapshot of logical lines)
  (dirty-p nil)         ;; when T, lines-cache must be refreshed from rope
  (line-index-root nil) ;; root of line-index-node tree (cached line mapping)
  (path nil)            ;; file path (if loaded from disk)
  (undo-stack '())      ;; undo stack (rope-native)
  (redo-stack '())      ;; redo stack (rope-native)
  undo-in-progress)     ;; undo active/inactive

;;; ------------------------------------------------------------
;;; Line splitter with conservation semantics
;;; ------------------------------------------------------------

(defun split-lines-preserve-empty (text)
  (let ((lines '())
        (start 0))
    (loop for i from 0 below (length text) do
          (when (char= (aref text i) #\Newline)
            (push (subseq text start i) lines)
            (setf start (1+ i))))
    ;; last line (even if empty)
    (push (subseq text start) lines)
    (nreverse lines)))

;;; ------------------------------------------------------------
;;; Buffer creation
;;; ------------------------------------------------------------

(defun make-buffer-from-text (text)
  "Create a new buffer from TEXT.
Internally, we split TEXT into lines, chunk them into ~4 KB blocks,
build a balanced rope from those chunks, build a line index over the rope,
and store a lines snapshot."
  (let* ((lines (split-lines-preserve-empty text))
         (vec   (make-array (length lines)
                            :initial-contents lines
                            :adjustable t
                            :fill-pointer (length lines)))
         (rope  (rope-from-lines vec))
         (index (build-line-index-from-rope rope)))
    (make-buffer
     :rope rope
     :lines-cache vec
     :dirty-p nil
     :line-index-root index
     :path nil)))

;;; ------------------------------------------------------------
;;; Core API (unchanged externally, now rope-backed)
;;; ------------------------------------------------------------

(defun buffer-ensure-lines-cache (buf)
  "Ensure BUF has a fresh lines snapshot from its rope.
The rest of the editor always works with lines; this function
bridges the storage (rope) and the view (lines)."
  (when (or (null (buffer-lines-cache buf))
            (buffer-dirty-p buf))
    (setf (buffer-lines-cache buf)
          (rope->lines (buffer-rope buf))
          (buffer-dirty-p buf) nil))
  (buffer-lines-cache buf))

(defun buffer-lines (buf)
  "Return the current lines snapshot for BUF."
  (buffer-ensure-lines-cache buf))

(defun buffer-line-count (buf)
  "Return the number of logical lines in BUF."
  (length (buffer-lines buf)))

(defun buffer-line (buf n)
  "Return line N (0-based) from BUF.
If a line index is available, use it to fetch the line directly from
the rope; otherwise, fall back to the cached lines snapshot."
  (let ((index (buffer-line-index-root buf)))
    (if (and index (buffer-rope buf))
        (multiple-value-bind (leaf local-index)
            (line-index-find-line index n)
          ;;(format t "~&LEAF: ~A, LOCAL-INEX: ~A" leaf local-index)
          (rope-leaf-get-line leaf local-index))
        (aref (buffer-lines buf) n))))

(defun buffer-copy-lines (buf)
  "Return a copy of the current lines snapshot."
  (copy-seq (buffer-lines buf)))

(defun buffer-length (buf)
  "Return total number of characters in BUF (flat length, including newlines)."
  (let ((lines (buffer-lines buf))
        (total 0))
    (loop for i from 0 below (length lines) do
          (incf total (length (aref lines i)))
          (when (< i (1- (length lines)))
            (incf total 1))) ;; newline between lines
    ;;(format t "~&[buffer-length] total(no-newlines)=~A" total)
    total))

(defun buffer-get-char (buf flat)
  "Return character at FLAT, or NIL if past end."
  (let* ((line-col (buffer-flat->offset buf flat)))
    (destructuring-bind (line . col) line-col
      (let ((text (buffer-line buf line)))
        (cond
          ;; inside line text
          ((< col (length text))
           (char text col))
          ;; at logical newline between lines → treat as #\Newline
          ((< line (1- (buffer-line-count buf)))
           #\Newline)
          ;; past end of buffer → signal end
          (t
           nil))))))

(defun buffer-substring (buf start-flat end-flat)
  (format t "~&[buffer-substring] start=~A end=~A" start-flat end-flat)
  (with-output-to-string (out)
    (loop for i from start-flat below end-flat do
          (write-char (buffer-get-char buf i) out))))

;;; ------------------------------------------------------------
;;; Text-span operations (still line/column based for now)
;;; ------------------------------------------------------------

(defun buffer-get-span (buf start-offset end-offset)
  (format t "~&[buffer-get-span] start=~A end=~A"
          start-offset end-offset)
  (destructuring-bind (start-line . start-col) start-offset
    (destructuring-bind (end-line . end-col) end-offset
      (cond
        ((= start-line end-line)
         (format t "~&[buffer-get-span] single-line")
         (subseq (buffer-line buf start-line) start-col end-col))
        (t
         (format t "~&[buffer-get-span] multi-line")
         (with-output-to-string (out)
           (write-string (subseq (buffer-line buf start-line) start-col) out)
           (write-char #\Newline out)
           (loop for line from (1+ start-line) below end-line do
                 (write-string (buffer-line buf line) out)
                 (write-char #\Newline out))
           (write-string (subseq (buffer-line buf end-line) 0 end-col) out)))))))

;; flat version of buffer-get-span

(defun buffer-get-flat-span (buf start-flat end-flat)
  (format t "~&[buffer-get-flat-span] start-flat=~A end-flat=~A"
          start-flat end-flat)
  (let ((start (buffer-flat->offset buf start-flat))
        (end   (buffer-flat->offset buf end-flat)))
    (format t "~&[buffer-get-flat-span] → start=~A end=~A" start end)
    (buffer-get-span buf start end)))

;;; ------------------------------------------------------------
;;; Stripping whitespace
;;; ------------------------------------------------------------

(defun strip-trailing-whitespace (buf)
  "Strip trailing spaces and tabs from every line in BUF."
  (loop for i from 0 below (buffer-line-count buf) do
        (buffer-replace-line
         buf i
         (string-right-trim '(#\Space #\Tab)
                            (buffer-line buf i)))))

(defun strip-final-empty-lines (buf)
  "Strip empty lines from the end of BUF."
  (loop while (and (> (buffer-line-count buf) 0)
                   (string= "" (buffer-line buf (1- (buffer-line-count buf)))))
        do (buffer-delete-line buf (1- (buffer-line-count buf)))))

;;; ------------------------------------------------------------
;;; File loading / saving
;;; ------------------------------------------------------------

(defun load-buffer-from-file (path)
  "Load a file at PATH into a new buffer.
The file content is split into lines, chunked, stored in a rope,
and indexed by line ranges."
  (with-open-file (in path :direction :input)
    (let ((content (make-string (file-length in))))
      (read-sequence content in)
      (let* ((lines (split-lines-preserve-empty content))
             (vec   (make-array (length lines)
                                :initial-contents lines
                                :adjustable t
                                :fill-pointer (length lines)))
             (rope  (rope-from-lines vec))
             (index (build-line-index-from-rope rope)))
        (make-buffer
         :rope rope
         :lines-cache vec
         :dirty-p nil
         :line-index-root index
         :path path)))))

(defun save-buffer-to-file (buf &optional path)
  "Save BUF to PATH (or its existing buffer-path).
We write the current lines snapshot back to disk."
  (let ((target (or path (buffer-path buf))))
    (unless target
      (error "No path specified for saving buffer."))
    (with-open-file (out target :direction :output :if-exists :supersede)
      (loop for i from 0 below (buffer-line-count buf)
            for line = (buffer-line buf i)
            do (write-string line out)
               (write-char #\Newline out)))
    (setf (buffer-dirty-p buf) nil
          (buffer-path buf) target)))

(defun buffer-max-line-length (buf)
  "Return the length of the longest line in BUF."
  (let ((max-len 0))
    (loop for i from 0 below (buffer-line-count buf)
          for line = (buffer-line buf i)
          do (setf max-len (max max-len (length line)))
          finally (return max-len))))
