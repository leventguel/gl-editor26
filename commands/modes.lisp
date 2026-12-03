(defpackage :gl-editor.commands.modes
  (:use :cl)
  (:import-from :gl-editor.core.state-dependents.visual-lines
		:visual-fragment-logical-line
		:visual-fragment-logical-end
		:visual-layout-fragments
		:visible-line-end)
  (:import-from :gl-editor.core.editor.editor-state
                :editor-selection-active-p
                :editor-selection-start-x
                :editor-selection-end-x
                :editor-selection-start-y
                :editor-selection-end-y
                :editor-selection-start-vx
                :editor-selection-end-vx
                :editor-selection-start-vy
                :editor-selection-end-vy
                :editor-buffer
                :editor-cursor-x
                :editor-cursor-y
                :editor-selection-mode
                :editor-cursor-mode
                :editor-cursor-geom
                :editor-cursor-mutation
                :editor-vertical-col
                :editor-vertical-start-line
                :editor-vertical-end-line
		:editor-visual-lines)
  (:import-from :gl-editor.core.state-dependents.cursor-state
                :sync-cursor-state)
  (:import-from :gl-editor.core.buffer.buffer-core
                :buffer-lines)
  (:import-from :gl-editor.core.state-dependents.visual-lines
                :visual->logical
                :logical->visual)
  (:import-from :gl-editor.selection.selection-controller
                :extend-selection
                :collapse-selection)
  (:import-from :gl-editor.commands.movement
                :move-left
                :move-right
                :move-up
                :move-down
                :move-word-left
                :move-word-right)
  (:export :set-editor-mode
           :handle-key))

(in-package :gl-editor.commands.modes)

(defun set-editor-mode (editor mode)
  (setf (editor-selection-mode editor) mode))

;;; ------------------------------------------------------------
;;; Mode + geometry aware HOME / END helpers
;;; ------------------------------------------------------------

(defun %home-position (editor)
  "Return the correct HOME column or vertical patch start."
  (cond
    ;; ------------------------------------------------------------
    ;; Vertical geometry: HOME jumps to top of vertical patch
    ;; ------------------------------------------------------------

    ;; Cursor geometry vertical
    ((eq (editor-cursor-geom editor) :vertical)
     (values (editor-vertical-col editor)
             (editor-vertical-start-line editor)))

    ;; Selection geometry vertical
    ((eq (editor-selection-mode editor) :vertical)
     (values (editor-vertical-col editor)
             (editor-vertical-start-line editor)))

    ;; ------------------------------------------------------------
    ;; Rectangular mode: HOME = left rectangle boundary
    ;; ------------------------------------------------------------
    ((and (eq (editor-cursor-mode editor) :rectangular) (editor-selection-active-p editor))
     (let ((sx (editor-selection-start-x editor))
           (ex (editor-selection-end-x editor)))
       (values (min sx ex) (editor-cursor-y editor))))

    ;; ------------------------------------------------------------
    ;; Visual rectangular mode: map visual start → logical
    ;; ------------------------------------------------------------
    ((and (eq (editor-cursor-mode editor) :visual-rectangular) (editor-selection-active-p editor))
     (multiple-value-bind (lx ly)
         (visual->logical
          editor
          (editor-selection-start-vy editor)
          (editor-selection-start-vx editor))
       (values lx ly)))

    ;; ------------------------------------------------------------
    ;; Linear mode: HOME = column 0
    ;; ------------------------------------------------------------
    (t
     (format t "~&HOME called!~&")
     (values 0 (editor-cursor-y editor)))))

(defun %end-position (editor)
  "Return the correct END column or vertical patch end."
  (cond
    ;; ------------------------------------------------------------
    ;; Vertical geometry: END jumps to bottom of vertical patch
    ;; ------------------------------------------------------------
    ((eq (editor-cursor-geom editor) :vertical)
     (let ((col (editor-vertical-col editor))
           (y1  (editor-vertical-end-line editor)))
       (values col y1)))

    ;; ------------------------------------------------------------
    ;; Rectangular mode: END = right rectangle boundary
    ;; ------------------------------------------------------------
    ((and (eq (editor-cursor-mode editor) :rectangular) (editor-selection-active-p editor))
     (let ((sx (editor-selection-start-x editor))
           (ex (editor-selection-end-x editor)))
       (values (max sx ex) (editor-cursor-y editor))))

    ;; ------------------------------------------------------------
    ;; Visual rectangular mode: map visual end → logical
    ;; ------------------------------------------------------------
    ((and (eq (editor-cursor-mode editor) :visual-rectangular) (editor-selection-active-p editor))
     (multiple-value-bind (lx ly)
         (visual->logical
          editor
          (editor-selection-end-vy editor)
          (editor-selection-end-vx editor))
       (values lx ly)))

    ;; ------------------------------------------------------------
    ;; Linear mode: END = end of line
    ;; ------------------------------------------------------------
    (t
     (let* ((buf  (editor-buffer editor))
            (line (editor-cursor-y editor))
            ;;(len  (length (aref (buffer-lines buf) line))))
	    (len  (visible-line-end editor line)))
            (format t "~&END LEN=~A~%" len)
       (values len line)))))

;;; ------------------------------------------------------------
;;; Key handling
;;; ------------------------------------------------------------

(defun handle-key (editor key shift ctrl alt)
  (declare (ignore alt))
  (cond
    ;; ------------------------------------------------------------
    ;; QUIT APP
    ;; ------------------------------------------------------------
    ((and ctrl (eq key :q))
     (glfw:set-window-should-close glfw:*window* t))

    ;; ------------------------------------------------------------
    ;; WORD MOVEMENT
    ;; ------------------------------------------------------------
    ((and ctrl (eq key :left))
     (let ((old-x (editor-cursor-x editor))
           (old-y (editor-cursor-y editor)))
       (move-word-left editor)
       (setf (editor-cursor-mutation editor) :move-word-left)
       (if shift
           (extend-selection editor old-x old-y)
           (when (editor-selection-active-p editor)
             (collapse-selection editor)))
       (sync-cursor-state editor)))

    ((and ctrl (eq key :right))
     (let ((old-x (editor-cursor-x editor))
           (old-y (editor-cursor-y editor)))
       (move-word-right editor)
       (setf (editor-cursor-mutation editor) :move-word-right)
       (if shift
           (extend-selection editor old-x old-y)
           (when (editor-selection-active-p editor)
             (collapse-selection editor)))
       (sync-cursor-state editor)))

    ;; ------------------------------------------------------------
    ;; CHAR MOVEMENT
    ;; ------------------------------------------------------------
    ((eq key :left)
     (let ((old-x (editor-cursor-x editor))
           (old-y (editor-cursor-y editor)))
       (move-left editor)
       (setf (editor-cursor-mutation editor) :move-left)
       (if shift
           (extend-selection editor old-x old-y)
           (when (editor-selection-active-p editor)
             (collapse-selection editor)))
       (sync-cursor-state editor)))

    ((eq key :right)
     (let ((old-x (editor-cursor-x editor))
           (old-y (editor-cursor-y editor)))
       (move-right editor)
       (setf (editor-cursor-mutation editor) :move-right)
       (if shift
           (extend-selection editor old-x old-y)
           (when (editor-selection-active-p editor)
             (collapse-selection editor)))
       (sync-cursor-state editor)))

    ;; ------------------------------------------------------------
    ;; UP / DOWN
    ;; ------------------------------------------------------------
    ((eq key :up)
     (let ((old-x (editor-cursor-x editor))
           (old-y (editor-cursor-y editor)))
       (move-up editor)
       (setf (editor-cursor-mutation editor) :move-up)
       (if shift
           (extend-selection editor old-x old-y)
           (when (editor-selection-active-p editor)
             (collapse-selection editor)))
       (sync-cursor-state editor)))

    ((eq key :down)
     (let ((old-x (editor-cursor-x editor))
           (old-y (editor-cursor-y editor)))
       (move-down editor)
       (setf (editor-cursor-mutation editor) :move-down)
       (if shift
           (extend-selection editor old-x old-y)
           (when (editor-selection-active-p editor)
             (collapse-selection editor)))
       (sync-cursor-state editor)))

    ;; ------------------------------------------------------------
    ;; HOME / END (mode + geometry aware)
    ;; ------------------------------------------------------------
    ((eq key :home)
     (let ((old-x (editor-cursor-x editor))
           (old-y (editor-cursor-y editor)))
       (multiple-value-bind (new-x new-y)
           (%home-position editor)
         (setf (editor-cursor-x editor) new-x
               (editor-cursor-y editor) new-y))
       (setf (editor-cursor-mutation editor) :home)
       (if shift
           (extend-selection editor old-x old-y)
           (when (editor-selection-active-p editor)
             (collapse-selection editor)))
       (sync-cursor-state editor)))

    ((eq key :end)
     (let ((old-x (editor-cursor-x editor))
           (old-y (editor-cursor-y editor)))
       (multiple-value-bind (new-x new-y)
           (%end-position editor)
         (setf (editor-cursor-x editor) new-x
               (editor-cursor-y editor) new-y))
       (setf (editor-cursor-mutation editor) :end)
       (if shift
           (extend-selection editor old-x old-y)
           (when (editor-selection-active-p editor)
             (collapse-selection editor)))
       (sync-cursor-state editor)))

    ;; ------------------------------------------------------------
    ;; ESC → collapse selection
    ;; ------------------------------------------------------------
    ((eq key :escape)
     (when (editor-selection-active-p editor)
       (collapse-selection editor))
     (sync-cursor-state editor))

    ;; ------------------------------------------------------------
    ;; OTHER KEYS: ignore here (handled by commands/input)
    ;; ------------------------------------------------------------
    (t nil)))
