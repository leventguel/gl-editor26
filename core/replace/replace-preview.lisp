(defpackage :gl-editor.core.replace.replace-preview
  (:use :cl)
  (:import-from :gl-editor.core.search.match
                #:match-start-offset
                #:match-end-offset)
  (:import-from :gl-editor.core.search.search-regex
                #:regex-find-all)
  (:import-from :gl-editor.core.search.search-engine
                #:find-all-matches)
  (:import-from :gl-editor.core.search.search-engine
                #:find-all-matches)
  (:export
    #:replace-preview))

(in-package :gl-editor.core.replace.replace-preview)

(defun replace-preview (buffer pattern replacement
                        &key case-sensitive whole-word regex)
  "Return list of (match . preview-text) pairs."
  (let ((matches (if regex
                     (regex-find-all buffer pattern)
                     (find-all-matches
                      buffer pattern
                      :case-sensitive case-sensitive
                      :whole-word whole-word))))
    (mapcar (lambda (m)
              (cons m replacement))
            matches)))
