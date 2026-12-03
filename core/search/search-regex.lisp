(defpackage :gl-editor.core.search.search-regex
  (:use :cl)
  (:import-from :gl-editor.core.buffer.buffer-core
    #:buffer-length
    #:buffer-get-char
    #:buffer-flat->offset)
  (:import-from :cl-ppcre
                #:scan)
  (:import-from :gl-editor.core.search.match
                :match
                :make-match
                :match-start-offset
                :match-end-offset
                :match-line
                :match-column)
  (:export
    #:regex-search
    #:regex-find-all))

(in-package :gl-editor.core.search.search-regex)

(defun %buffer-to-string (buffer start)
  "Extract buffer text from START to end as a string.
Used only for regex backend."
  (let ((len (buffer-length buffer)))
    (with-output-to-string (out)
      (loop for i from start below len do
            (write-char (buffer-get-char buffer i) out)))))

(defun regex-search (buffer pattern start)
  "Return first regex match as a MATCH struct or NIL."
  (let* ((text (%buffer-to-string buffer start))
         (pos (scan pattern text)))
    (when pos
      (destructuring-bind (s e) pos
        (let* ((flat-start (+ start s))
               (flat-end   (+ start e))
               (loc (buffer-flat->offset buffer flat-start)))
          (make-instance :match
                         :start-offset flat-start
                         :end-offset flat-end
                         :line (car loc)
                         :column (cdr loc)))))))

(defun regex-find-all (buffer pattern)
  "Return list of MATCH structs for all regex matches."
  (let* ((text (%buffer-to-string buffer 0))
         (results '())
         (pos 0))
    (loop
      (multiple-value-bind (s e)
          (scan pattern text :start pos)
        (unless s
          (return (nreverse results)))
        (let* ((flat-start s)
               (flat-end   e)
               (loc (buffer-flat->offset buffer flat-start)))
          (push (make-match
                 :start-offset flat-start
                 :end-offset   flat-end
                 :line         (car loc)
                 :column       (cdr loc))
                results)
          (setf pos e))))))
