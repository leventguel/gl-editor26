(defpackage :gl-editor.core.search.search-history
  (:use :cl)
  (:export
   :*search-history*
   :add-search-history
   :search-history
   :clear-search-history))

(in-package #:gl-editor.core.search.search-history)

(defparameter *search-history* nil)

(defun add-search-history (query)
  (when (and query
             (plusp (length query)))
    (pushnew query
             *search-history*
             :test #'string=)))

(defun search-history ()
  *search-history*)

(defun clear-search-history ()
  (setf *search-history* nil))
