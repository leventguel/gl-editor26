(defpackage :gl-editor.canonical-helpers.canonical-helpers
  (:use :cl)
  (:import-from :gl-editor.core.editor.editor-state
		:editor
		:editor-cursor-x
		:editor-cursor-y
		:editor-goal-column
		:editor-selection-active-p
		:editor-canonical-selection)
  (:import-from :gl-editor.core.state-dependents.cursor-state
		:sync-cursor-state)
  (:import-from :gl-editor.canonical.canonical
		:canonical-selection
		:canonical-selection-active-p
		:canonical-selection-logical-start)
  (:import-from :gl-editor.selection.selection
		:sync-editor->canonical
		:sync-canonical->editor)
  (:export :%set-logical-cursor-canonical))

(in-package :gl-editor.canonical-helpers.canonical-helpers)

(defun %set-logical-cursor-canonical (editor x y &key (update-goal t))

  (format t
        "~&PASSED OVERS in SET-LOGICAL-CURSOR-CANONICAL x=~A y=~A~%"
        x
        y)

  ;; update legacy cursor
  (setf (editor-cursor-x editor) x
        (editor-cursor-y editor) y)

  (format t
        "~&AFTER SET-LOGICAL-CURSOR-CANONICAL x=~A y=~A~%"
        x
        y)
  
  (when update-goal
    (setf (editor-goal-column editor) x))

  (format t
        "~&AFTER UPDATE-GOAL x=~A editor-goal-column=~A~%"
        x
        (editor-goal-column editor))
  
  ;; sync legacy selection fields to canonical
  (sync-editor->canonical editor)
  (sync-canonical->editor editor)

  ;; sync cursor geometry
  (sync-cursor-state editor :mode :logical))
