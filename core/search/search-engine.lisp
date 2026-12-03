(defpackage :gl-editor.core.search.search-engine
  (:use :cl)
  (:import-from :gl-editor.core.buffer.buffer-core
                :buffer-line
                :buffer-line-count
                :buffer-length
                :buffer-get-char
                :buffer-offset->flat
                :buffer-flat->offset)
  (:import-from :gl-editor.core.search.match
                :match
                :match-start-offset
                :match-end-offset
                :match-line
                :match-column
                :make-match)
  (:import-from :gl-editor.core.search.search-regex
                :regex-search
                :regex-find-all)
  (:export
   #:make-search-context
   #:init-search-context
   #:search-context
   #:search-forward
   #:search-backward
   #:find-all-matches))

(in-package :gl-editor.core.search.search-engine)

(defstruct search-context
  buffer
  pattern
  case-sensitive
  whole-word
  regex
  start-offset
  column)

(defun init-search-context (buffer pattern &key (case-sensitive t) whole-word regex start)
  (make-search-context
   :buffer buffer
   :pattern pattern
   :case-sensitive (or case-sensitive t)
   :whole-word whole-word
   :regex regex
   :start-offset (or start 0)))

(defun %char-equal (a b case-sensitive)
  ;; treat NIL as "no character" → never equal
  (and a b
       (if case-sensitive
           (char= a b)
           (char= (char-downcase a) (char-downcase b))))
)

(defun %word-char-p (ch)
  (or (alphanumericp ch)
      (char= ch #\_)))

(defun %whole-word-match-p (buffer start end)
  (let ((buf-len (buffer-length buffer)))
    ;; left boundary
    (when (> start 0)
      (let ((left (buffer-get-char buffer (1- start))))
        (format t "~&[buffer-get-char] left=~A → ~A" (1- start) (buffer-get-char buffer (1- start)))
        (when (%word-char-p left)
          (return-from %whole-word-match-p nil))))
    ;; right boundary
    (when (< end buf-len)
      (let ((right (buffer-get-char buffer end)))
        (format t "~&[buffer-get-char] right=~A → ~A" end (buffer-get-char buffer end))
        (when (%word-char-p right)
          (return-from %whole-word-match-p nil))))
    t))

(defun %match-at (buffer pattern offset case-sensitive whole-word)
  "Fast char-by-char match at flat OFFSET.
Returns a MATCH struct or NIL."
  (let* ((pat-len (length pattern))
         (buf-len (buffer-length buffer)))
    (format t "~&[%match-at] offset=~A pat-len=~A buf-len=~A" offset pat-len buf-len)
    (when (and (> pat-len 0)
               (<= (+ offset pat-len) buf-len))
      ;; char-by-char compare
      (loop for i from 0 below pat-len do
            (let ((c1 (buffer-get-char buffer (+ offset i)))
                  (c2 (aref pattern i)))
              (format t "~&[buffer-get-char] c1=~A → ~A" (+ offset i) (buffer-get-char buffer (+ offset i)))
              (unless (%char-equal c1 c2 case-sensitive)
                (return-from %match-at nil))))
      ;; whole-word boundary check
      (when whole-word
        (unless (%whole-word-match-p buffer offset (+ offset pat-len))
          (return-from %match-at nil)))
      ;; compute line/column
      (let* ((pos  (buffer-flat->offset buffer offset))
             (flat (buffer-offset->flat buffer pos))
             (pos2 (buffer-flat->offset buffer flat)))

         (format t "~&[%match-at] pos=(~A . ~A)" (car pos) (cdr pos))
         (format t "~&[%match-at] flat=~A" flat)
         (format t "~&[%match-at] pos2=(~A . ~A)" (car pos2) (cdr pos2))

        (make-match
         :start-offset offset
         :end-offset (+ offset pat-len)
         :line (car pos)
         :column (cdr pos))))))

;;; ------------------------------------------------------------
;;; Optimized forward/backward search with skip heuristic
;;; ------------------------------------------------------------

(defun search-forward (buffer pattern &key start case-sensitive whole-word regex)
  ;; regex mode takes precedence when explicitly requested
  (when regex
    (return-from search-forward (regex-search buffer pattern (or start 0))))

  ;; literal search (default)
  (let* ((buf-len (buffer-length buffer))
         (pat-len (length pattern))
         (ctx (init-search-context buffer pattern
                                   :case-sensitive case-sensitive
                                   :whole-word whole-word
                                   :regex regex
                                   :start (or start buf-len))))
    (when (> pat-len 0)
      (let* ((cs (search-context-case-sensitive ctx))
             (first (aref pattern 0))
             (i (min (search-context-start-offset ctx)
                     buf-len)))
        (loop while (< i buf-len) do
              (let ((c (buffer-get-char buffer i)))
                (format t "~&[buffer-get-char] c=~A → ~A" i (buffer-get-char buffer i))
                (if (%char-equal c first cs)
                    (let ((m (%match-at buffer pattern i cs
                                        (search-context-whole-word ctx))))
                      (when m
                        (return m))
		      (incf i))))
                (incf i 1))))))

(defun search-backward (buffer pattern &key start case-sensitive whole-word regex)
  ;; regex mode takes precedence
  (when regex
    (let* ((matches (regex-find-all buffer pattern))
           (pos     (or start (buffer-length buffer))))
      ;; iterate matches in reverse to get the nearest one before POS
      (dolist (m (reverse matches))
        (when (< (match-start-offset m) pos)
          (return-from search-backward m)))
      (return-from search-backward nil)))

  ;; literal search (default)
  (let* ((buf-len (buffer-length buffer))
         (pat-len (length pattern))
         (ctx (init-search-context buffer pattern
                                   :case-sensitive case-sensitive
                                   :whole-word whole-word
                                   :regex regex
                                   :start (or start buf-len))))
    (when (> pat-len 0)
      (let* ((cs    (search-context-case-sensitive ctx))
             (first (aref pattern 0))
             (i     (min (search-context-start-offset ctx)
                         (- buf-len pat-len))))
        (loop while (> i 0) do
              (let ((c (buffer-get-char buffer i)))
                (format t "~&[buffer-get-char] c=~A → ~A" i (buffer-get-char buffer i))
                (if (%char-equal c first cs)
                    (let ((m (%match-at buffer pattern i cs
                                        (search-context-whole-word ctx))))
                      (when m
                        (return m))
                      (decf i 1))
                    (decf i 1))))))))

(defun find-all-matches (buffer pattern &key case-sensitive whole-word regex)
  ;; regex mode takes precedence
  (when regex
    (return-from find-all-matches (regex-find-all buffer pattern)))

  ;; literal search (default)
  (let ((matches '())
        (buf-len (buffer-length buffer))
        (pat-len (length pattern)))
    (when (> pat-len 0)
      (let* ((cs (or case-sensitive t))
             (first (aref pattern 0))
             (i 0))
        (loop while (<= i (- buf-len pat-len)) do
              (let ((c (buffer-get-char buffer i)))
                (format t "~&[buffer-get-char] c=~A → ~A" i (buffer-get-char buffer i))
                (if (%char-equal c first cs)
                    (let ((m (%match-at buffer pattern i cs whole-word)))
                      (when m
                        (push m matches))
                      (incf i 1))
                    (incf i 1))))))
    (nreverse matches)))
