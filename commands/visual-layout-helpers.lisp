;;; ---------------------------------------------------------------------------
;;; visual-layout-helpers.lisp
;;; ---------------------------------------------------------------------------
;;; Helper functions for switching between inclusive/exclusive visual layout
;;; modes and synchronizing cursor + selection visual coordinates.
;;;
;;; These helpers do not define commands and do not belong to the core layout
;;; engine. They are orchestration utilities used by editor commands.
;;; ---------------------------------------------------------------------------

(defpackage :gl-editor.commands.visual-layout-helpers
  (:use :cl)
  (:import-from :gl-editor.core.editor.editor-state
    :editor-visual-layout-mode
    :editor-visual-layout-exclusive
    :editor-visual-layout-inclusive
    :editor-visual-lines
    :editor-selection-active-p
    :editor-selection-start-x
    :editor-selection-start-y
    :editor-selection-end-x
    :editor-selection-end-y
    :editor-selection-start-vx
    :editor-selection-start-vy
    :editor-selection-end-vx
    :editor-selection-end-vy
    :editor-cursor-x
    :editor-cursor-y
    :editor-cursor-node)
  (:import-from :gl-editor.core.state-dependents.cursor-state
    :sync-cursor-state)
  (:import-from :gl-editor.core.state-dependents.visual-lines
    :logical->visual)
  (:export :toggle-visual-layout-mode
	   :sync-editor-visual-coordinates
	   :recompute-cursor-visual-position
	   :recompute-selection-visual-position))

(in-package :gl-editor.commands.visual-layout-helpers)

;;; ---------------------------------------------------------------------------
;;; Toggle visual layout mode (:exclusive ↔ :inclusive)
;;; ---------------------------------------------------------------------------

(defun toggle-visual-layout-mode (editor)
  "Toggle between :exclusive and :inclusive visual layout modes.
   Updates editor-visual-lines and synchronizes cursor + selection visual
   coordinates accordingly."

  (with-accessors ((visual-layout-mode        editor-visual-layout-mode)
                   (visual-layout-exclusive   editor-visual-layout-exclusive)
                   (visual-layout-inclusive   editor-visual-layout-inclusive)
                   (visual-lines              editor-visual-lines))     
      editor

    ;; flip mode
    (setf visual-layout-mode
          (ecase visual-layout-mode
            (:exclusive :inclusive)
            (:inclusive :exclusive)))

    ;; switch active visual-lines
    (setf visual-lines
          (ecase visual-layout-mode
            (:exclusive visual-layout-exclusive)
            (:inclusive visual-layout-inclusive)))

    ;; recompute visual coordinates
    (sync-editor-visual-coordinates editor)

    visual-layout-mode))

;;; ---------------------------------------------------------------------------
;;; Sync visual coordinates for cursor + selection
;;; ---------------------------------------------------------------------------

(defun sync-editor-visual-coordinates (editor)
  "Synchronize cursor and selection visual coordinates after switching
   visual layout mode."
  (recompute-cursor-visual-position editor)
  (recompute-selection-visual-position editor))


;;; ---------------------------------------------------------------------------
;;; Cursor visual position recomputation
;;; ---------------------------------------------------------------------------

(defun recompute-cursor-visual-position (editor)
  "Recompute cursor visual coordinates using existing sync-cursor-state."
  (sync-cursor-state editor :mode :logical))


;;; ---------------------------------------------------------------------------
;;; Selection visual position recomputation
;;; ---------------------------------------------------------------------------

(defun recompute-selection-visual-position (editor)
  "Recompute visual selection coordinates based on logical selection bounds."
  (when (editor-selection-active-p editor)

    ;; start
    (multiple-value-bind (sx sy)
        (logical->visual editor
                         (editor-selection-start-y editor)
                         (editor-selection-start-x editor))
      (setf (editor-selection-start-vx editor) sx
            (editor-selection-start-vy editor) sy))

    ;; end
    (multiple-value-bind (ex ey)
        (logical->visual editor
                         (editor-selection-end-y editor)
                         (editor-selection-end-x editor))
      (setf (editor-selection-end-vx editor) ex
            (editor-selection-end-vy editor) ey))))
