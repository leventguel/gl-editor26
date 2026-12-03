(defpackage :gl-editor.core.search.incremental-search
  (:use :cl)
  (:import-from :gl-editor.core.search.search-engine
		#:search-forward)
  (:export
    #:incremental-search))

(in-package :gl-editor.core.search.incremental-search)

(defun incremental-search (buffer pattern cursor-offset
                           &key case-sensitive whole-word regex)
  "Return the next match for the current incremental pattern."
  (search-forward buffer pattern
                  :start cursor-offset
                  :case-sensitive case-sensitive
                  :whole-word whole-word
                  :regex regex))
