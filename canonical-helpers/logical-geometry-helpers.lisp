;;; ---------------------------------------------------------------------------
;;; logical-geometry-helpers.lisp
;;; ---------------------------------------------------------------------------
;;; Helper functions for switching between inclusive/exclusive logical geometry
;;; modes and synchronizing canonical + legacy selection state.
;;;
;;; These helpers do not define commands and do not belong to the core geometry
;;; engine. They are orchestration utilities used by editor commands.
;;; ---------------------------------------------------------------------------

(defpackage :gl-editor.canonical-helpers.logical-geometry-helpers
  (:use :cl)
  (:import-from :gl-editor.core.editor.editor-state
    :editor-logical-geometry-mode
    :editor-canonical-selection
    :editor-selection-active-p
    :editor-selection-start-x
    :editor-selection-start-y
    :editor-selection-end-x
    :editor-selection-end-y
    :editor-cursor-x
    :editor-cursor-y)
  (:import-from :gl-editor.selection.selection
    :sync-editor->canonical
    :sync-canonical->editor)
  (:import-from :gl-editor.selection.selection-geometry
    :extract-selection-geometry)
  (:import-from :gl-editor.selection.selection-geometry-canonical
    :extract-selection-geometry-canonical)
  (:export
    :toggle-logical-geometry-mode
    :extract-current-geometry))

(in-package :gl-editor.canonical-helpers.logical-geometry-helpers)

;;; ---------------------------------------------------------------------------
;;; Toggle logical geometry mode (:inclusive ↔ :exclusive)
;;; ---------------------------------------------------------------------------

(defun toggle-logical-geometry-mode (editor)
  "Toggle between :inclusive and :exclusive logical geometry modes.
   This affects geometry extraction only. Semantic operations (delete/copy/cut/paste)
   always use canonical-exclusive geometry."

  (with-accessors ((mode editor-logical-geometry-mode)) editor
    (setf mode
          (ecase mode
            (:inclusive :exclusive)
            (:exclusive :inclusive)))
    mode))

;;; ---------------------------------------------------------------------------
;;; Unified geometry extractor
;;; ---------------------------------------------------------------------------

(defun extract-current-geometry (editor)
  "Return geometry according to editor-logical-geometry-mode.
   Inclusive → legacy geometry
   Exclusive → canonical geometry"

  (case (editor-logical-geometry-mode editor)
    (:inclusive (extract-selection-geometry editor))
    (:exclusive (extract-selection-geometry-canonical editor))))
