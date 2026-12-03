(defpackage :gl-editor.clipboard.clipboard-entry
  (:use :cl)
  (:import-from :gl-editor.core.geometry
    :selection-geometry)
  (:export
    :clipboard-entry
    :clipboard-entry-mode-kind
    :clipboard-entry-text-data
    :clipboard-entry-geometry-logical
    :clipboard-entry-geometry-visual
    :clipboard-entry-geometry-vertical
    :clipboard-entry-timestamp))

(in-package :gl-editor.clipboard.clipboard-entry)

(defstruct clipboard-entry
  mode-kind            ;; :linear :rectangular :visual-rectangular
  text-data            ;; string or vector/list of strings

  ;; geometry snapshots for invertible operations
  geometry-logical     ;; selection-geometry (for :linear and :rectangular)
  geometry-visual      ;; selection-geometry (for :visual-rectangular)
  geometry-vertical    ;; plist: (:col X :start-line Y0 :end-line Y1)

  timestamp)
