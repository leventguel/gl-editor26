(defpackage :gl-editor.core.search.search-selection
  (:use :cl)
  (:import-from :gl-editor.core.search.match
		:match-end-offset
		:match-start-offset
		:match-column
		:match-line)
  (:export
   :select-match
   :match-selection-range))

(in-package #:gl-editor.core.search.search-selection)

(defun select-match (editor match)
  (declare (ignore editor match))
  nil)

(defun match-selection-range (match)
  (values (match-start-offset match)
          (match-end-offset match)))
